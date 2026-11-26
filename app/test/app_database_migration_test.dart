import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/database/app_database.dart';

/// The version-1 tables, exactly as the first app build created them.
const _v1 = [
  'CREATE TABLE "sites" ("id" TEXT NOT NULL, "org_id" TEXT NOT NULL, "name" TEXT NOT NULL, '
      '"address" TEXT NULL, PRIMARY KEY ("id"))',
  'CREATE TABLE "forms" ("form_id" TEXT NOT NULL, "org_id" TEXT NOT NULL, "version_id" TEXT NOT NULL, '
      '"version" INTEGER NOT NULL, "title" TEXT NOT NULL, "definition" TEXT NOT NULL, '
      '"published_at" INTEGER NOT NULL, PRIMARY KEY ("form_id"))',
  'CREATE TABLE "kv_entries" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"))',
];

void main() {
  test('a phone on schema 1 upgrades to the latest schema and keeps its data', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _v1) {
            raw.execute(sql);
          }
          raw.execute("INSERT INTO sites VALUES ('s1', 'org1', 'Main kitchen', NULL)");
          raw.execute("INSERT INTO kv_entries VALUES ('sync.org1.since', '2026-11-25T10:00:00Z')");
          raw.userVersion = 1;
        },
      ),
    );
    addTearDown(db.close);

    expect((await db.select(db.sites).get()).single.name, 'Main kitchen');
    expect(await db.readKv('sync.org1.since'), '2026-11-25T10:00:00Z');
    expect(await db.select(db.audits).get(), isEmpty, reason: 'the new table exists');
  });

  test('a phone on schema 3 gets the new audits column and keeps its audits', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _v1) {
            raw.execute(sql);
          }
          raw.execute(_v2Audits);
          raw.execute(
            "INSERT INTO audits (id, org_id, form_id, form_version_id, form_title, definition, status, "
            "created_by, created_by_name, started_at, updated_at) VALUES ('a1', 'org1', 'f1', 'v1', "
            "'Fire', '{}', 'in_progress', 'u1', 'Asha', 0, 0)",
          );
          raw.execute(_v3Attachments);
          raw.userVersion = 3;
        },
      ),
    );
    addTearDown(db.close);
    final audit = (await db.select(db.audits).get()).single;
    expect((audit.id, audit.syncError), ('a1', null));
  });
}

/// The audits table as schema 2/3 created it (no sync_error yet).
const _v2Audits =
    'CREATE TABLE "audits" ("id" TEXT NOT NULL, "org_id" TEXT NOT NULL, "form_id" TEXT NOT NULL, '
    '"form_version_id" TEXT NOT NULL, "form_title" TEXT NOT NULL, "definition" TEXT NOT NULL, '
    '"site_id" TEXT NULL, "site_name" TEXT NULL, "status" TEXT NOT NULL, '
    '"answers" TEXT NOT NULL DEFAULT \'{}\', "evidence" TEXT NOT NULL DEFAULT \'{}\', '
    '"score_percent" REAL NULL, "grade_label" TEXT NULL, "grade_color" TEXT NULL, '
    '"auto_failed" INTEGER NOT NULL DEFAULT 0, "created_by" TEXT NOT NULL, '
    '"created_by_name" TEXT NOT NULL, "started_at" INTEGER NOT NULL, "updated_at" INTEGER NOT NULL, '
    '"submitted_at" INTEGER NULL, "dirty" INTEGER NOT NULL DEFAULT 1, '
    '"server_updated_at" TEXT NULL, PRIMARY KEY ("id"))';

const _v3Attachments =
    'CREATE TABLE "attachments" ("id" TEXT NOT NULL, "org_id" TEXT NOT NULL, "audit_id" TEXT NOT NULL, '
    '"field_id" TEXT NOT NULL, "kind" TEXT NOT NULL, "mime" TEXT NOT NULL, "bytes" BLOB NOT NULL, '
    '"size" INTEGER NOT NULL, "created_at" INTEGER NOT NULL, "action_id" TEXT NULL, '
    '"uploaded" INTEGER NOT NULL DEFAULT 0, PRIMARY KEY ("id"))';
