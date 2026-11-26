import 'database.dart';

/// Database schema changes, applied in order, each exactly once.
///
/// RULES: never edit or delete a migration that has run anywhere. To change
/// the schema, ADD a new one. (Same idea as Drift's `onUpgrade` in trackex.)
/// They live in Dart (not .sql files) so the production build always
/// contains them, wherever it runs from.
const migrations = <(String, String)>[
  (
    '001_users_orgs_sites',
    '''
    CREATE TABLE users (
      id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      email         text NOT NULL UNIQUE,          -- always stored lower-case
      name          text NOT NULL,
      password_hash text NOT NULL,
      created_at    timestamptz NOT NULL DEFAULT now()
    );

    CREATE TABLE organizations (
      id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name       text NOT NULL,
      created_at timestamptz NOT NULL DEFAULT now()
    );

    CREATE TABLE memberships (
      org_id     uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      user_id    uuid NOT NULL REFERENCES users ON DELETE CASCADE,
      role       text NOT NULL CHECK (role IN ('owner', 'admin', 'inspector')),
      created_at timestamptz NOT NULL DEFAULT now(),
      PRIMARY KEY (org_id, user_id)
    );

    CREATE TABLE refresh_tokens (
      id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id     uuid NOT NULL REFERENCES users ON DELETE CASCADE,
      token_hash  text NOT NULL UNIQUE,            -- SHA-256, never the token itself
      expires_at  timestamptz NOT NULL,
      revoked_at  timestamptz,
      created_at  timestamptz NOT NULL DEFAULT now()
    );

    CREATE TABLE sites (
      id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      org_id     uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      name       text NOT NULL,
      address    text,
      created_at timestamptz NOT NULL DEFAULT now(),
      updated_at timestamptz NOT NULL DEFAULT now(),
      deleted_at timestamptz                      -- "tombstone" so phones learn about deletes
    );
    CREATE INDEX sites_org_updated ON sites (org_id, updated_at);
  ''',
  ),
  (
    '002_forms',
    '''
    -- A checklist. `definition` is the DRAFT the builder edits.
    CREATE TABLE forms (
      id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      org_id          uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      title           text NOT NULL,
      definition      jsonb NOT NULL,
      current_version int  NOT NULL DEFAULT 0,       -- 0 = never published
      created_by      uuid REFERENCES users ON DELETE SET NULL,
      created_at      timestamptz NOT NULL DEFAULT now(),
      updated_at      timestamptz NOT NULL DEFAULT now(),
      published_at    timestamptz,
      archived_at     timestamptz
    );
    CREATE INDEX forms_org_updated ON forms (org_id, updated_at);

    -- Every publish freezes a copy. Audits point at a version, so editing
    -- the checklist later never changes an audit that was already done.
    CREATE TABLE form_versions (
      id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      form_id      uuid NOT NULL REFERENCES forms ON DELETE CASCADE,
      version      int  NOT NULL,
      definition   jsonb NOT NULL,
      published_by uuid REFERENCES users ON DELETE SET NULL,
      published_at timestamptz NOT NULL DEFAULT now(),
      UNIQUE (form_id, version)
    );
  ''',
  ),
  (
    '003_audits_attachments',
    '''
    -- An audit. The id comes FROM THE PHONE (made offline), so uploading
    -- the same audit twice updates it instead of creating a duplicate.
    CREATE TABLE audits (
      id              uuid PRIMARY KEY,
      org_id          uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      form_id         uuid NOT NULL REFERENCES forms,
      form_version_id uuid NOT NULL REFERENCES form_versions,
      definition      jsonb NOT NULL,                 -- frozen copy of the checklist
      site_id         uuid REFERENCES sites,
      site_name       text,
      status          text NOT NULL CHECK (status IN ('in_progress', 'submitted')),
      answers         jsonb NOT NULL DEFAULT '{}',
      evidence        jsonb NOT NULL DEFAULT '{}',
      score           double precision,
      max_score       double precision,
      score_percent   double precision,
      grade_label     text,
      grade_color     text,
      auto_failed     boolean NOT NULL DEFAULT false,
      created_by      uuid REFERENCES users ON DELETE SET NULL,
      created_by_name text NOT NULL,
      started_at      timestamptz NOT NULL,
      submitted_at    timestamptz,
      created_at      timestamptz NOT NULL DEFAULT now(),
      updated_at      timestamptz NOT NULL DEFAULT now(),
      deleted_at      timestamptz
    );
    CREATE INDEX audits_org_updated ON audits (org_id, updated_at);

    -- Photos and signatures. The bytes live in the file store, not here.
    CREATE TABLE attachments (
      id          uuid PRIMARY KEY,                    -- also from the phone
      org_id      uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      audit_id    uuid NOT NULL REFERENCES audits ON DELETE CASCADE,
      field_id    text NOT NULL,
      kind        text NOT NULL CHECK (kind IN ('photo', 'signature', 'action_proof')),
      action_id   uuid,
      mime        text NOT NULL,
      size        int  NOT NULL,
      storage_key text NOT NULL,
      created_by  uuid REFERENCES users ON DELETE SET NULL,
      created_at  timestamptz NOT NULL DEFAULT now()
    );
    CREATE INDEX attachments_audit ON attachments (audit_id);
  ''',
  ),
  (
    '004_corrective_actions',
    '''
    -- "Fix this": raised from a failed question, owned by someone, verified
    -- by someone else. The id comes from the phone (raised offline).
    CREATE TABLE corrective_actions (
      id               uuid PRIMARY KEY,
      org_id           uuid NOT NULL REFERENCES organizations ON DELETE CASCADE,
      audit_id         uuid NOT NULL REFERENCES audits ON DELETE CASCADE,
      field_id         text,
      title            text NOT NULL,
      description      text,
      priority         text NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
      status           text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'submitted', 'done')),
      owner_id         uuid REFERENCES users ON DELETE SET NULL,
      owner_name       text,
      due_date         date,
      proof_note       text,
      send_back_reason text,
      verified_by      uuid REFERENCES users ON DELETE SET NULL,
      verified_at      timestamptz,
      created_by       uuid REFERENCES users ON DELETE SET NULL,
      created_by_name  text NOT NULL,
      created_at       timestamptz NOT NULL DEFAULT now(),
      updated_at       timestamptz NOT NULL DEFAULT now(),
      deleted_at       timestamptz
    );
    CREATE INDEX actions_org_updated ON corrective_actions (org_id, updated_at);
    CREATE INDEX actions_audit ON corrective_actions (audit_id);
  ''',
  ),
];

/// Applies pending migrations; returns the names it applied.
Future<List<String>> migrate(Db db) {
  return db.transaction((tx) async {
    // Only one server instance may migrate at a time.
    await tx.query('SELECT pg_advisory_xact_lock(4242)');
    await tx.runScript('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        name       text PRIMARY KEY,
        applied_at timestamptz NOT NULL DEFAULT now()
      )''');
    final done = {
      for (final row in await tx.query('SELECT name FROM schema_migrations')) row['name'] as String,
    };
    final applied = <String>[];
    for (final (name, sql) in migrations) {
      if (done.contains(name)) continue;
      await tx.runScript(sql);
      await tx.query('INSERT INTO schema_migrations (name) VALUES (@name)', {
        'name': name,
      });
      applied.add(name);
    }
    return applied;
  });
}
