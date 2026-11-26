import '../auth/request_auth.dart';
import '../db/database.dart';

/// What a phone needs to work offline, and what changed since it last asked.
///
/// The phone sends the `serverTime` from its previous sync as `since`; we
/// return everything updated after it (plus deleted/archived rows as
/// "tombstones", so the phone can remove them). A small overlap window
/// covers rows committed while the previous sync was running; the phone
/// stores rows by id, so receiving one twice is harmless.
class SyncService {
  SyncService(this._db);

  final Db _db;

  static const overlap = Duration(seconds: 5);

  Future<Map<String, Object?>> pull(OrgAccess access, DateTime? since) async {
    final serverTime = (await _db.queryOne('SELECT now() AS t'))!['t'] as DateTime;
    final from = (since ?? DateTime.utc(2000)).subtract(overlap);
    final params = {'org': access.orgId, 'from': from};

    final sites = await _db.query('''
      SELECT id, name, address, updated_at AS "updatedAt", deleted_at AS "deletedAt"
      FROM sites WHERE org_id = @org AND updated_at > @from''', params);

    // The LATEST published version of each form that changed.
    final forms = await _db.query('''
      SELECT f.id AS "formId", f.title, v.id AS "versionId", v.version, v.definition,
             v.published_at AS "publishedAt", f.updated_at AS "updatedAt",
             (f.archived_at IS NOT NULL) AS archived
      FROM forms f JOIN form_versions v ON v.form_id = f.id AND v.version = f.current_version
      WHERE f.org_id = @org AND f.updated_at > @from''', params);

    // Audits (inspectors: their own; admins: everyone's), with tombstones.
    final scope = {...params, 'user': access.userId, 'admin': access.isAdmin};
    final audits = await _db.query(
      '''
      SELECT a.id, a.form_id AS "formId", a.form_version_id AS "formVersionId",
             (SELECT f.title FROM forms f WHERE f.id = a.form_id) AS "formTitle", a.definition,
             a.site_id AS "siteId", a.site_name AS "siteName", a.status, a.answers, a.evidence,
             a.score_percent AS "scorePercent", a.grade_label AS "gradeLabel", a.grade_color AS "gradeColor",
             a.auto_failed AS "autoFailed", a.created_by AS "createdBy", a.created_by_name AS "createdByName",
             a.started_at AS "startedAt", a.submitted_at AS "submittedAt",
             a.updated_at AS "updatedAt", a.deleted_at AS "deletedAt"
      FROM audits a
      WHERE a.org_id = @org AND a.updated_at > @from AND (@admin OR a.created_by = @user)''',
      scope,
    );

    // File DETAILS only; the phone downloads bytes when it needs them.
    final attachments = await _db.query(
      '''
      SELECT t.id, t.audit_id AS "auditId", t.field_id AS "fieldId", t.kind,
             t.action_id AS "actionId", t.mime, t.size
      FROM attachments t JOIN audits a ON a.id = t.audit_id
      WHERE t.org_id = @org AND t.created_at > @from
        AND (@admin OR a.created_by = @user OR EXISTS (
          SELECT 1 FROM corrective_actions c
          WHERE c.id = t.action_id AND (c.created_by = @user OR c.owner_id = @user)))''',
      scope,
    );

    final actions = await _db.query('''
      SELECT c.id, c.audit_id AS "auditId", c.field_id AS "fieldId", c.title, c.description, c.priority,
             c.status, c.owner_id AS "ownerId", c.owner_name AS "ownerName",
             to_char(c.due_date, 'YYYY-MM-DD') AS "dueDate", c.proof_note AS "proofNote",
             c.send_back_reason AS "sendBackReason", c.created_by AS "createdBy",
             c.created_by_name AS "createdByName", c.updated_at AS "updatedAt", c.deleted_at AS "deletedAt",
             f.title AS "auditTitle", a.site_name AS "siteName"
      FROM corrective_actions c
      JOIN audits a ON a.id = c.audit_id JOIN forms f ON f.id = a.form_id
      WHERE c.org_id = @org AND c.updated_at > @from
        AND (@admin OR c.created_by = @user OR c.owner_id = @user)''', scope);

    return {
      'actions': actions,
      'serverTime': serverTime,
      'sites': sites,
      'forms': forms,
      'audits': audits,
      'attachments': attachments,
    };
  }
}
