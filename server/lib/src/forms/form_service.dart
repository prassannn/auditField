import 'dart:convert';

import 'package:audit_core/audit_core.dart';

import '../auth/request_auth.dart';
import '../db/database.dart';
import '../http/api_error.dart';

/// Checklists: a DRAFT that admins edit, and immutable PUBLISHED versions
/// that inspectors fill in.
class FormService {
  FormService(this._db);

  final Db _db;

  static const _summary = '''
    f.id, f.title, f.current_version AS "currentVersion", f.updated_at AS "updatedAt",
    f.published_at AS "publishedAt", f.archived_at AS "archivedAt",
    (f.published_at IS NULL OR f.updated_at > f.published_at) AS "hasDraftChanges"''';

  /// Admins see every form; inspectors only published, active ones.
  Future<List<Map<String, dynamic>>> list(OrgAccess access) => _db.query(
    '''
    SELECT $_summary FROM forms f
    WHERE f.org_id = @org AND f.archived_at IS NULL
      AND (@admin OR f.current_version > 0)
    ORDER BY f.title''',
    {'org': access.orgId, 'admin': access.isAdmin},
  );

  Future<Map<String, dynamic>> get(OrgAccess access, String id) async {
    final row = await _db.queryOne(
      'SELECT $_summary, f.definition FROM forms f WHERE f.id = @id AND f.org_id = @org',
      {'id': id, 'org': access.orgId},
    );
    return row ?? (throw const ApiError.notFound('Checklist not found.'));
  }

  /// Parses untrusted JSON through audit_core: junk is dropped, so what we
  /// store is always a clean, well-formed definition.
  static FormDefinition _clean(Object? raw) {
    if (raw is! Map) throw const ApiError.badRequest('"definition" must be an object.');
    return FormDefinition.fromJson(Map<String, Object?>.from(raw));
  }

  Future<Map<String, dynamic>> create(OrgAccess access, Object? rawDefinition) async {
    final definition = _clean(rawDefinition ?? {'title': 'Untitled checklist'});
    final title = definition.title.trim().isEmpty ? 'Untitled checklist' : definition.title.trim();
    final row = await _db.queryOne(
      '''
      INSERT INTO forms (org_id, title, definition, created_by)
      VALUES (@org, @title, CAST(@definition AS jsonb), @user) RETURNING id''',
      {
        'org': access.orgId,
        'title': title,
        'definition': jsonEncode(definition.toJson()),
        'user': access.userId,
      },
    );
    return get(access, row!['id'] as String);
  }

  /// Saves the draft. Inspectors keep using the last PUBLISHED version.
  Future<Map<String, dynamic>> saveDraft(OrgAccess access, String id, Object? rawDefinition) async {
    final definition = _clean(rawDefinition);
    final row = await _db.queryOne(
      '''
      UPDATE forms SET definition = CAST(@definition AS jsonb), title = @title, updated_at = now()
      WHERE id = @id AND org_id = @org AND archived_at IS NULL RETURNING id''',
      {
        'id': id,
        'org': access.orgId,
        'title': definition.title.trim().isEmpty ? 'Untitled checklist' : definition.title.trim(),
        'definition': jsonEncode(definition.toJson()),
      },
    );
    if (row == null) throw const ApiError.notFound('Checklist not found.');
    return get(access, id);
  }

  /// Freezes the draft as the next version, if it has no errors.
  Future<Map<String, dynamic>> publish(OrgAccess access, String id) async {
    final form = await get(access, id);
    if (form['archivedAt'] != null) throw const ApiError.notFound('Checklist not found.');
    final definition = _clean(form['definition']);
    final issues = checkDefinition(definition);
    final errors = issues.where((i) => i.isError).toList();
    if (errors.isNotEmpty) {
      throw ApiError.validation(
        'Fix these problems before publishing.',
        details: [for (final i in errors) i.toJson()],
      );
    }
    await _db.transaction((tx) async {
      // FOR UPDATE: two admins publishing at once can't create the same version.
      final current = await tx.queryOne(
        'SELECT current_version FROM forms WHERE id = @id FOR UPDATE',
        {'id': id},
      );
      final version = (current!['current_version'] as int) + 1;
      await tx.query(
        '''
        INSERT INTO form_versions (form_id, version, definition, published_by)
        VALUES (@id, @version, CAST(@definition AS jsonb), @user)''',
        {
          'id': id,
          'version': version,
          'definition': jsonEncode(definition.toJson()),
          'user': access.userId,
        },
      );
      await tx.query(
        '''
        UPDATE forms SET current_version = @version, published_at = now(), updated_at = now()
        WHERE id = @id''',
        {'id': id, 'version': version},
      );
    });
    return {
      ...await get(access, id),
      'warnings': [for (final i in issues) i.toJson()],
    };
  }

  /// Archived forms disappear for new audits; old audits keep their version.
  Future<void> archive(OrgAccess access, String id) async {
    final row = await _db.queryOne(
      '''
      UPDATE forms SET archived_at = now(), updated_at = now()
      WHERE id = @id AND org_id = @org AND archived_at IS NULL RETURNING id''',
      {'id': id, 'org': access.orgId},
    );
    if (row == null) throw const ApiError.notFound('Checklist not found.');
  }

  /// One exact published version (audits reference these).
  Future<Map<String, dynamic>> version(OrgAccess access, String versionId) async {
    final row = await _db.queryOne(
      '''
      SELECT v.id, v.form_id AS "formId", v.version, v.definition, v.published_at AS "publishedAt"
      FROM form_versions v JOIN forms f ON f.id = v.form_id
      WHERE v.id = @id AND f.org_id = @org''',
      {'id': versionId, 'org': access.orgId},
    );
    return row ?? (throw const ApiError.notFound('Checklist version not found.'));
  }

  /// Adds the built-in example checklists (from audit_core), published.
  Future<List<Map<String, dynamic>>> installSamples(OrgAccess access) async {
    final out = <Map<String, dynamic>>[];
    for (final json in [fireSafetyFormJson, kitchenHygieneFormJson]) {
      final form = await create(access, json);
      out.add(await publish(access, form['id'] as String));
    }
    return out;
  }
}
