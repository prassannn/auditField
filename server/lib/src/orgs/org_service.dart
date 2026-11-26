import '../auth/request_auth.dart';
import '../db/database.dart';
import '../http/api_error.dart';

class OrgService {
  OrgService(this._db);

  final Db _db;

  Future<List<Map<String, dynamic>>> listForUser(String userId) => _db.query(
    '''SELECT o.id, o.name, m.role FROM memberships m
           JOIN organizations o ON o.id = m.org_id
           WHERE m.user_id = @user ORDER BY o.name''',
    {'user': userId},
  );

  /// Creates an org with the creator as its owner (one transaction).
  Future<Map<String, dynamic>> create(String userId, String name) {
    return _db.transaction((tx) async {
      final org = (await tx.queryOne(
        'INSERT INTO organizations (name) VALUES (@name) RETURNING id, name',
        {'name': name},
      ))!;
      await tx.query(
        "INSERT INTO memberships (org_id, user_id, role) VALUES (@org, @user, 'owner')",
        {'org': org['id'], 'user': userId},
      );
      return {...org, 'role': 'owner'};
    });
  }

  Future<List<Map<String, dynamic>>> members(String orgId) => _db.query(
    '''SELECT u.id AS "userId", u.email, u.name, m.role FROM memberships m
           JOIN users u ON u.id = m.user_id WHERE m.org_id = @org ORDER BY u.name''',
    {'org': orgId},
  );

  /// Adds an EXISTING account (they register first, then an admin adds them).
  Future<Map<String, dynamic>> addMember(
    OrgAccess access,
    String email,
    Role role,
  ) async {
    if (role == Role.owner) {
      throw const ApiError.badRequest(
        'A member can be an admin or an inspector.',
      );
    }
    final user = await _db.queryOne(
      'SELECT id, email, name FROM users WHERE email = @email',
      {'email': email.trim().toLowerCase()},
    );
    if (user == null) {
      throw const ApiError.notFound(
        'No account uses that email yet. Ask them to register first.',
      );
    }
    final inserted = await _db.queryOne(
      '''INSERT INTO memberships (org_id, user_id, role) VALUES (@org, @user, @role)
         ON CONFLICT DO NOTHING RETURNING role''',
      {'org': access.orgId, 'user': user['id'], 'role': role.name},
    );
    if (inserted == null) {
      throw const ApiError.conflict(
        'already_member',
        'This person is already a member.',
      );
    }
    return {
      'userId': user['id'],
      'email': user['email'],
      'name': user['name'],
      'role': role.name,
    };
  }

  Future<void> removeMember(OrgAccess access, String userId) async {
    final row = await _db.queryOne(
      'SELECT role FROM memberships WHERE org_id = @org AND user_id = @user',
      {'org': access.orgId, 'user': userId},
    );
    if (row == null) throw const ApiError.notFound();
    if (row['role'] == 'owner') throw const ApiError.forbidden("The owner can't be removed.");
    await _db.query(
      'DELETE FROM memberships WHERE org_id = @org AND user_id = @user',
      {'org': access.orgId, 'user': userId},
    );
  }
}
