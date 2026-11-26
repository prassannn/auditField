import '../auth/request_auth.dart';
import '../db/database.dart';
import '../http/api_error.dart';

/// Places where audits happen (a restaurant, a floor, a warehouse).
class SiteService {
  SiteService(this._db);

  final Db _db;

  static const _columns =
      'id, name, address, created_at AS "createdAt", updated_at AS "updatedAt", deleted_at AS "deletedAt"';

  Future<List<Map<String, dynamic>>> list(OrgAccess access) => _db.query(
    'SELECT $_columns FROM sites WHERE org_id = @org AND deleted_at IS NULL ORDER BY name',
    {'org': access.orgId},
  );

  Future<Map<String, dynamic>> get(OrgAccess access, String id) async {
    final row = await _db.queryOne(
      'SELECT $_columns FROM sites WHERE id = @id AND org_id = @org AND deleted_at IS NULL',
      {'id': id, 'org': access.orgId},
    );
    return row ?? (throw const ApiError.notFound('Site not found.'));
  }

  Future<Map<String, dynamic>> create(
    OrgAccess access, {
    required String name,
    String? address,
  }) async => (await _db.queryOne(
    'INSERT INTO sites (org_id, name, address) VALUES (@org, @name, @address) RETURNING $_columns',
    {'org': access.orgId, 'name': name, 'address': address},
  ))!;

  Future<Map<String, dynamic>> update(
    OrgAccess access,
    String id, {
    String? name,
    String? address,
  }) async {
    final row = await _db.queryOne(
      '''UPDATE sites SET name = COALESCE(@name, name), address = COALESCE(@address, address),
           updated_at = now()
         WHERE id = @id AND org_id = @org AND deleted_at IS NULL RETURNING $_columns''',
      {'id': id, 'org': access.orgId, 'name': name, 'address': address},
    );
    return row ?? (throw const ApiError.notFound('Site not found.'));
  }

  /// Soft delete: phones learn about it on their next sync.
  Future<void> delete(OrgAccess access, String id) async {
    final row = await _db.queryOne(
      '''UPDATE sites SET deleted_at = now(), updated_at = now()
         WHERE id = @id AND org_id = @org AND deleted_at IS NULL RETURNING id''',
      {'id': id, 'org': access.orgId},
    );
    if (row == null) throw const ApiError.notFound('Site not found.');
  }
}
