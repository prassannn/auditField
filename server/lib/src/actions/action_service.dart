import '../auth/request_auth.dart';
import '../db/database.dart';
import '../http/api_error.dart';

/// Corrective actions and their workflow:
///
///   open ──start──▶ in_progress ──submit proof──▶ submitted ──verify──▶ done
///     └──────────────submit proof────────────────▲    │
///                                                └─send back─▶ in_progress
///
/// The OWNER does the work (start, submit proof). A VERIFIER (an admin, or
/// whoever raised it) checks it, and can't be the owner (no marking your
/// own homework), unless they're an admin.
class ActionService {
  ActionService(this._db);

  final Db _db;

  static const priorities = {'low', 'medium', 'high', 'critical'};

  static const _columns = '''
    c.id, c.audit_id AS "auditId", c.field_id AS "fieldId", c.title, c.description, c.priority,
    c.status, c.owner_id AS "ownerId", c.owner_name AS "ownerName",
    to_char(c.due_date, 'YYYY-MM-DD') AS "dueDate", c.proof_note AS "proofNote",
    c.send_back_reason AS "sendBackReason", c.verified_by AS "verifiedBy", c.verified_at AS "verifiedAt",
    c.created_by AS "createdBy", c.created_by_name AS "createdByName",
    (SELECT f.title FROM audits a JOIN forms f ON f.id = a.form_id WHERE a.id = c.audit_id) AS "auditTitle",
    (SELECT a.site_name FROM audits a WHERE a.id = c.audit_id) AS "siteName",
    c.created_at AS "createdAt", c.updated_at AS "updatedAt", c.deleted_at AS "deletedAt"''';

  /// Inspectors see actions they raised or own; admins see all.
  static const visibleTo = '(@admin OR c.created_by = @user OR c.owner_id = @user)';

  Map<String, Object?> _scope(OrgAccess a) => {
    'org': a.orgId,
    'user': a.userId,
    'admin': a.isAdmin,
  };

  Future<Map<String, dynamic>> get(OrgAccess access, String id, {Db? db}) async {
    final row = await (db ?? _db).queryOne(
      'SELECT $_columns FROM corrective_actions c WHERE c.id = @id AND c.org_id = @org AND c.deleted_at IS NULL AND $visibleTo',
      {'id': id, ..._scope(access)},
    );
    return row ?? (throw const ApiError.notFound('Action not found.'));
  }

  Future<List<Map<String, dynamic>>> list(OrgAccess access, {String? status}) => _db.query(
    '''
    SELECT $_columns FROM corrective_actions c
    WHERE c.org_id = @org AND c.deleted_at IS NULL AND $visibleTo
      AND (CAST(@status AS text) IS NULL OR c.status = @status)
    ORDER BY c.due_date NULLS LAST, c.updated_at DESC''',
    {..._scope(access), 'status': status},
  );

  /// Create (with the phone's id) or edit the details.
  Future<Map<String, dynamic>> upsert(OrgAccess access, String id, Map<String, Object?> body) {
    return _db.transaction((tx) async {
      final title = '${body['title'] ?? ''}'.trim();
      if (title.isEmpty) throw const ApiError.badRequest('"title" is required.');
      final priority = '${body['priority'] ?? 'medium'}';
      if (!priorities.contains(priority)) throw const ApiError.badRequest('Unknown priority.');
      final ownerId = body['ownerId'] as String?;
      if (ownerId != null) {
        final member = await tx.queryOne(
          'SELECT 1 FROM memberships WHERE org_id = @org AND user_id = CAST(@u AS uuid)',
          {'org': access.orgId, 'u': ownerId},
        );
        if (member == null) {
          throw const ApiError.badRequest('The owner must be a member of this organization.');
        }
      }
      final due = body['dueDate'] == null ? null : DateTime.tryParse('${body['dueDate']}');
      if (body['dueDate'] != null && due == null) {
        throw const ApiError.badRequest('Invalid "dueDate".');
      }
      final params = {
        'id': id,
        'title': title,
        'description': (body['description'] as String?)?.trim(),
        'priority': priority,
        'owner': ownerId,
        'due': due == null ? null : '${due.year}-${due.month}-${due.day}',
      };

      final existing = await tx.queryOne(
        'SELECT org_id, created_by, updated_at, deleted_at FROM corrective_actions WHERE id = @id FOR UPDATE',
        {'id': id},
      );
      if (existing == null) {
        final auditId = body['auditId'];
        if (auditId is! String) throw const ApiError.badRequest('"auditId" is required.');
        final audit = await tx.queryOne(
          'SELECT 1 FROM audits WHERE id = CAST(@a AS uuid) AND org_id = @org AND deleted_at IS NULL',
          {'a': auditId, 'org': access.orgId},
        );
        if (audit == null) throw const ApiError.badRequest('Unknown audit.');
        await tx.query(
          '''
          INSERT INTO corrective_actions (id, org_id, audit_id, field_id, title, description, priority,
            owner_id, owner_name, due_date, created_by, created_by_name)
          VALUES (@id, @org, CAST(@audit AS uuid), @field, @title, @description, @priority,
            CAST(@owner AS uuid), (SELECT name FROM users WHERE id = CAST(@owner AS uuid)),
            CAST(@due AS date), @user, (SELECT name FROM users WHERE id = @user))''',
          {
            ...params,
            'org': access.orgId,
            'audit': auditId,
            'field': body['fieldId'],
            'user': access.userId,
          },
        );
        return get(access, id, db: tx);
      }
      if (existing['org_id'] != access.orgId || existing['deleted_at'] != null) {
        throw const ApiError.notFound('Action not found.');
      }
      if (!access.isAdmin && existing['created_by'] != access.userId) {
        throw const ApiError.forbidden();
      }
      _checkNotStale(
        existing['updated_at'] as DateTime,
        body['expectedUpdatedAt'],
        existing['created_by'] == access.userId,
      );
      await tx.query(
        '''
        UPDATE corrective_actions SET title = @title, description = @description, priority = @priority,
          owner_id = CAST(@owner AS uuid), owner_name = (SELECT name FROM users WHERE id = CAST(@owner AS uuid)),
          due_date = CAST(@due AS date), updated_at = now()
        WHERE id = @id''',
        params,
      );
      return get(access, id, db: tx);
    });
  }

  void _checkNotStale(DateTime current, Object? expected, bool sameAuthor) {
    if (expected == null && sameAuthor) return; // retried create
    final seen = expected is String ? DateTime.tryParse(expected) : null;
    if (seen == null || !seen.isAtSameMomentAs(current)) {
      throw const ApiError.conflict('conflict', 'This action was changed somewhere else.');
    }
  }

  /// Moves an action through its workflow, checking who may do what.
  Future<Map<String, dynamic>> transition(OrgAccess access, String id, Map<String, Object?> body) {
    return _db.transaction((tx) async {
      final row = await tx.queryOne(
        '''
        SELECT status, owner_id, created_by FROM corrective_actions
        WHERE id = @id AND org_id = @org AND deleted_at IS NULL FOR UPDATE''',
        {'id': id, 'org': access.orgId},
      );
      if (row == null) throw const ApiError.notFound('Action not found.');
      final to = '${body['to']}';
      final from = row['status'] as String;
      final note = (body['note'] as String?)?.trim();
      final isOwner = row['owner_id'] == access.userId;
      final isVerifier = access.isAdmin || (row['created_by'] == access.userId && !isOwner);
      if (from == to) return get(access, id, db: tx); // repeated request: already there

      switch ((from, to)) {
        case ('open', 'in_progress'):
          if (!isOwner && !access.isAdmin) {
            throw const ApiError.forbidden('Only the owner can start this.');
          }
          await tx.query(
            "UPDATE corrective_actions SET status = 'in_progress', updated_at = now() WHERE id = @id",
            {'id': id},
          );
        case ('open' || 'in_progress', 'submitted'):
          if (!isOwner && !access.isAdmin) {
            throw const ApiError.forbidden('Only the owner can submit proof.');
          }
          final proofPhotos = await tx.queryOne(
            "SELECT count(*) AS n FROM attachments WHERE action_id = @id AND kind = 'action_proof'",
            {'id': id},
          );
          if ((note ?? '').isEmpty && (proofPhotos!['n'] as int) == 0) {
            throw const ApiError.validation('Add a note or a photo showing what was done.');
          }
          await tx.query(
            "UPDATE corrective_actions SET status = 'submitted', proof_note = @note, updated_at = now() WHERE id = @id",
            {'id': id, 'note': note},
          );
        case ('submitted', 'done'):
          if (!isVerifier) throw const ApiError.forbidden("You can't verify your own action.");
          await tx.query(
            '''
            UPDATE corrective_actions SET status = 'done', verified_by = @user, verified_at = now(),
              send_back_reason = NULL, updated_at = now()
            WHERE id = @id''',
            {'id': id, 'user': access.userId},
          );
        case ('submitted', 'in_progress'):
          if (!isVerifier) throw const ApiError.forbidden("You can't send back your own action.");
          if ((note ?? '').isEmpty) throw const ApiError.badRequest('Say what still needs doing.');
          await tx.query(
            "UPDATE corrective_actions SET status = 'in_progress', send_back_reason = @note, updated_at = now() WHERE id = @id",
            {'id': id, 'note': note},
          );
        default:
          throw ApiError.conflict(
            'invalid_transition',
            'An action that is "$from" can\'t become "$to".',
          );
      }
      return get(access, id, db: tx);
    });
  }
}
