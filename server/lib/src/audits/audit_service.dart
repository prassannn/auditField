import 'dart:convert';
import 'dart:typed_data';

import 'package:audit_core/audit_core.dart';

import '../auth/request_auth.dart';
import '../db/database.dart';
import '../files/file_store.dart';
import '../http/api_error.dart';

/// Audits uploaded by phones (and later edited on the web).
///
/// Safe to RETRY: phones on bad networks resend things. The same audit id
/// updates the same row, a repeated upload of a file is ignored, and
/// submitting twice returns the first result.
class AuditService {
  AuditService(this._db, this._files);

  final Db _db;
  final FileStore _files;

  static const maxUploadBytes = 10 * 1024 * 1024;
  static const allowedMimes = {'image/jpeg', 'image/png', 'image/webp'};

  static const _columns = '''
    a.id, a.form_id AS "formId", a.form_version_id AS "formVersionId", a.definition,
    a.site_id AS "siteId", a.site_name AS "siteName", a.status, a.answers, a.evidence,
    a.score, a.max_score AS "maxScore", a.score_percent AS "scorePercent",
    a.grade_label AS "gradeLabel", a.grade_color AS "gradeColor", a.auto_failed AS "autoFailed",
    a.created_by AS "createdBy", a.created_by_name AS "createdByName",
    a.started_at AS "startedAt", a.submitted_at AS "submittedAt",
    a.updated_at AS "updatedAt", a.deleted_at AS "deletedAt"''';

  /// Inspectors see their own audits; admins see everyone's.
  static const visibleTo = '(@admin OR a.created_by = @user)';

  Map<String, Object?> _scope(OrgAccess access) => {
    'org': access.orgId,
    'user': access.userId,
    'admin': access.isAdmin,
  };

  Future<Map<String, dynamic>> get(OrgAccess access, String id, {Db? db}) async {
    final row = await (db ?? _db).queryOne(
      'SELECT $_columns FROM audits a WHERE a.id = @id AND a.org_id = @org AND a.deleted_at IS NULL AND $visibleTo',
      {'id': id, ..._scope(access)},
    );
    return row ?? (throw const ApiError.notFound('Audit not found.'));
  }

  Future<List<Map<String, dynamic>>> list(OrgAccess access, {String? status, int limit = 100}) =>
      _db.query(
        '''
    SELECT $_columns FROM audits a
    WHERE a.org_id = @org AND a.deleted_at IS NULL AND $visibleTo
      AND (CAST(@status AS text) IS NULL OR a.status = @status)
    ORDER BY a.updated_at DESC LIMIT @limit''',
        {..._scope(access), 'status': status, 'limit': limit.clamp(1, 500)},
      );

  /// Create or update an audit's answers. `expectedUpdatedAt` is the
  /// server's `updatedAt` the client last saw; if the row has changed since,
  /// someone else edited it → 409 "conflict" with the current version.
  Future<Map<String, dynamic>> upsert(OrgAccess access, String id, Map<String, Object?> body) {
    return _db.transaction((tx) async {
      final existing = await tx.queryOne(
        'SELECT org_id, status, updated_at, created_by, deleted_at FROM audits WHERE id = @id FOR UPDATE',
        {'id': id},
      );
      final answers = body['answers'] is Map ? jsonEncode(body['answers']) : '{}';
      final evidence = body['evidence'] is Map ? jsonEncode(body['evidence']) : '{}';

      if (existing == null) {
        await _insert(tx, access, id, body, answers, evidence);
        return get(access, id, db: tx);
      }
      if (existing['org_id'] != access.orgId || existing['deleted_at'] != null) {
        throw const ApiError.notFound('Audit not found.');
      }
      if (!access.isAdmin && existing['created_by'] != access.userId) {
        throw const ApiError.forbidden();
      }
      if (existing['status'] == 'submitted') {
        throw ApiError.conflict(
          'already_submitted',
          'This audit was already submitted.',
          details: await get(access, id, db: tx),
        );
      }
      // No expectedUpdatedAt from the SAME author = a retried first upload
      // whose reply got lost. Anyone else must prove they saw the latest.
      final isCreateRetry =
          body['expectedUpdatedAt'] == null && existing['created_by'] == access.userId;
      if (!isCreateRetry) {
        _checkNotStale(existing['updated_at'] as DateTime, body['expectedUpdatedAt']);
      }
      final siteId = await _checkSite(tx, access, body['siteId']);
      await tx.query(
        '''
        UPDATE audits SET answers = CAST(@answers AS jsonb), evidence = CAST(@evidence AS jsonb),
          site_id = @site, site_name = (SELECT name FROM sites WHERE id = @site), updated_at = now()
        WHERE id = @id''',
        {'id': id, 'answers': answers, 'evidence': evidence, 'site': siteId},
      );
      return get(access, id, db: tx);
    });
  }

  Future<void> _insert(
    Db tx,
    OrgAccess access,
    String id,
    Map<String, Object?> body,
    String answers,
    String evidence,
  ) async {
    final versionId = body['formVersionId'];
    if (versionId is! String) throw const ApiError.badRequest('"formVersionId" is required.');
    final version = await tx.queryOne(
      '''
      SELECT v.form_id, v.definition FROM form_versions v JOIN forms f ON f.id = v.form_id
      WHERE v.id = CAST(@v AS uuid) AND f.org_id = @org''',
      {'v': versionId, 'org': access.orgId},
    );
    if (version == null) throw const ApiError.badRequest('Unknown checklist version.');
    final siteId = await _checkSite(tx, access, body['siteId']);
    final startedAt = DateTime.tryParse('${body['startedAt']}') ?? DateTime.now();
    await tx.query(
      '''
      INSERT INTO audits (id, org_id, form_id, form_version_id, definition, site_id, site_name, status,
        answers, evidence, created_by, created_by_name, started_at)
      VALUES (@id, @org, @form, CAST(@version AS uuid), CAST(@definition AS jsonb), @site,
        (SELECT name FROM sites WHERE id = @site), 'in_progress',
        CAST(@answers AS jsonb), CAST(@evidence AS jsonb), @user,
        (SELECT name FROM users WHERE id = @user), @started)''',
      {
        'id': id,
        'org': access.orgId,
        'form': version['form_id'],
        'version': versionId,
        'definition': jsonEncode(version['definition']),
        'site': siteId,
        'answers': answers,
        'evidence': evidence,
        'user': access.userId,
        'started': startedAt.toUtc(),
      },
    );
  }

  Future<String?> _checkSite(Db tx, OrgAccess access, Object? siteId) async {
    if (siteId == null) return null;
    if (siteId is! String) throw const ApiError.badRequest('Invalid site.');
    final site = await tx.queryOne(
      'SELECT id FROM sites WHERE id = CAST(@id AS uuid) AND org_id = @org',
      {'id': siteId, 'org': access.orgId},
    );
    if (site == null) throw const ApiError.badRequest('Unknown site.');
    return siteId;
  }

  void _checkNotStale(DateTime current, Object? expected) {
    final seen = expected is String ? DateTime.tryParse(expected) : null;
    if (seen == null || !seen.isAtSameMomentAs(current)) {
      throw const ApiError.conflict(
        'conflict',
        'This audit was changed somewhere else. Choose which version to keep.',
      );
    }
  }

  /// Validates and scores ON THE SERVER with audit_core (never trusting a
  /// score sent by a phone), then freezes the audit.
  Future<Map<String, dynamic>> submit(OrgAccess access, String id, Map<String, Object?> body) {
    return _db.transaction((tx) async {
      final row = await tx.queryOne(
        'SELECT status, updated_at, created_by FROM audits WHERE id = @id AND org_id = @org AND deleted_at IS NULL FOR UPDATE',
        {'id': id, 'org': access.orgId},
      );
      if (row == null) throw const ApiError.notFound('Audit not found.');
      if (!access.isAdmin && row['created_by'] != access.userId) throw const ApiError.forbidden();
      if (row['status'] == 'submitted') return get(access, id, db: tx); // a retry: already done
      if (body.containsKey('expectedUpdatedAt')) {
        _checkNotStale(row['updated_at'] as DateTime, body['expectedUpdatedAt']);
      }
      final audit = await get(access, id, db: tx);
      final definition = FormDefinition.fromJson(
        Map<String, Object?>.from(audit['definition'] as Map),
      );
      final answers = Map<String, Object?>.from(audit['answers'] as Map);
      final evidence = {
        for (final e in (audit['evidence'] as Map).entries)
          '${e.key}': FieldEvidence.fromJson(Map<String, Object?>.from(e.value as Map)),
      };
      final errors = validateAnswers(
        definition,
        answers,
        evidence: evidence,
        realPhotoIds: await _photoIds(tx, id),
        actionFieldIds: await actionFieldIds(tx, id),
      );
      if (errors.isNotEmpty) {
        throw ApiError.validation(
          'Some answers need attention.',
          details: [
            for (final e in errors) {'fieldId': e.fieldId, 'message': e.message},
          ],
        );
      }
      final result = evaluateAudit(definition, answers);
      final now = DateTime.now().toUtc();
      final claimed = DateTime.tryParse('${body['submittedAt']}')?.toUtc();
      // When it was submitted on the phone (maybe hours ago, offline), but
      // never in the future.
      final submittedAt = claimed != null && claimed.isBefore(now.add(const Duration(minutes: 5)))
          ? claimed
          : now;
      await tx.query(
        '''
        UPDATE audits SET status = 'submitted', submitted_at = @submitted, updated_at = now(),
          score = @score, max_score = @max, score_percent = @percent,
          grade_label = @grade, grade_color = @color, auto_failed = @failed
        WHERE id = @id''',
        {
          'id': id,
          'submitted': submittedAt,
          'score': result.score?.score,
          'max': result.score?.maxScore,
          'percent': result.scorePercent,
          'grade': result.grade?.label,
          'color': result.grade?.color,
          'failed': result.autoFailed,
        },
      );
      return get(access, id, db: tx);
    });
  }

  Future<Map<String, Set<String>>> _photoIds(Db tx, String auditId) async {
    final out = <String, Set<String>>{};
    for (final r in await tx.query(
      "SELECT id, field_id FROM attachments WHERE audit_id = @id AND kind = 'photo'",
      {'id': auditId},
    )) {
      (out[r['field_id'] as String] ??= {}).add(r['id'] as String);
    }
    return out;
  }

  /// Questions that already have a corrective action (they satisfy a
  /// "requires a corrective action when failed" rule).
  Future<Set<String>> actionFieldIds(Db tx, String auditId) async => {
    for (final r in await tx.query(
      'SELECT DISTINCT field_id FROM corrective_actions WHERE audit_id = @id AND field_id IS NOT NULL AND deleted_at IS NULL',
      {'id': auditId},
    ))
      r['field_id'] as String,
  };

  // ---- Attachments ----

  /// Stores one file. Uploading the same id again is a no-op (safe retry).
  Future<Map<String, dynamic>> putAttachment(
    OrgAccess access,
    String auditId,
    String attachmentId, {
    required String fieldId,
    required String kind,
    required String mime,
    required Uint8List bytes,
    String? actionId,
  }) async {
    if (!const {'photo', 'signature', 'action_proof'}.contains(kind)) {
      throw const ApiError.badRequest('Unknown attachment kind.');
    }
    if (!allowedMimes.contains(mime)) {
      throw const ApiError.badRequest('Only JPEG, PNG or WebP images.');
    }
    if (bytes.length > maxUploadBytes) {
      throw const ApiError.badRequest('Files can be at most 10 MB.');
    }
    if (bytes.isEmpty) throw const ApiError.badRequest('The file is empty.');

    final existing = await _db.queryOne(
      'SELECT id, audit_id, org_id FROM attachments WHERE id = @id',
      {'id': attachmentId},
    );
    if (existing != null) {
      if (existing['org_id'] != access.orgId || existing['audit_id'] != auditId) {
        throw const ApiError.notFound();
      }
      return {'id': attachmentId, 'alreadyUploaded': true};
    }
    if (kind == 'action_proof') {
      // Proof belongs to an ACTION: its owner may add it even if they
      // can't see the audit it came from.
      await _checkActionAccess(access, auditId, actionId);
    } else {
      final audit = await get(access, auditId); // checks org + visibility
      if (audit['status'] == 'submitted') {
        throw const ApiError.conflict('already_submitted', 'This audit was already submitted.');
      }
    }
    final key = '${access.orgId}/$auditId/$attachmentId';
    await _files.write(key, bytes);
    await _db.query(
      '''
      INSERT INTO attachments (id, org_id, audit_id, field_id, kind, action_id, mime, size, storage_key, created_by)
      VALUES (@id, @org, @audit, @field, @kind, CAST(@action AS uuid), @mime, @size, @key, @user)
      ON CONFLICT (id) DO NOTHING''',
      {
        'id': attachmentId,
        'org': access.orgId,
        'audit': auditId,
        'field': fieldId,
        'kind': kind,
        'action': actionId,
        'mime': mime,
        'size': bytes.length,
        'key': key,
        'user': access.userId,
      },
    );
    return {'id': attachmentId, 'alreadyUploaded': false};
  }

  Future<void> _checkActionAccess(OrgAccess access, String auditId, String? actionId) async {
    if (actionId == null) {
      throw const ApiError.badRequest('"actionId" is required for proof photos.');
    }
    final action = await _db.queryOne(
      '''
      SELECT 1 FROM corrective_actions c
      WHERE c.id = CAST(@action AS uuid) AND c.audit_id = @audit AND c.org_id = @org AND c.deleted_at IS NULL
        AND (@admin OR c.created_by = @user OR c.owner_id = @user)''',
      {'action': actionId, 'audit': auditId, ..._scope(access)},
    );
    if (action == null) throw const ApiError.notFound('Action not found.');
  }

  Future<List<Map<String, dynamic>>> attachmentsOf(OrgAccess access, String auditId) async {
    await get(access, auditId);
    return _db.query(
      '''
      SELECT id, audit_id AS "auditId", field_id AS "fieldId", kind, action_id AS "actionId", mime, size
      FROM attachments WHERE audit_id = @id ORDER BY created_at''',
      {'id': auditId},
    );
  }

  Future<(Uint8List, String)> readAttachment(OrgAccess access, String attachmentId) async {
    final row = await _db.queryOne(
      'SELECT audit_id, action_id, kind, mime, storage_key FROM attachments WHERE id = @id AND org_id = @org',
      {'id': attachmentId, 'org': access.orgId},
    );
    if (row == null) throw const ApiError.notFound('File not found.');
    // Same visibility as what the file belongs to.
    if (row['kind'] == 'action_proof') {
      await _checkActionAccess(access, row['audit_id'] as String, row['action_id'] as String?);
    } else {
      await get(access, row['audit_id'] as String);
    }
    final bytes = await _files.read(row['storage_key'] as String);
    if (bytes == null) throw const ApiError.notFound('File not found.');
    return (bytes, row['mime'] as String);
  }
}
