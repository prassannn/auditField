import 'package:dart_frog/dart_frog.dart';

import '../db/database.dart';
import '../http/api_error.dart';
import '../http/body.dart';
import 'auth_service.dart';

/// Roles in an organization, weakest first.
enum Role {
  inspector,
  admin,
  owner;

  static Role fromName(String name) => Role.values.byName(name);

  bool atLeast(Role other) => index >= other.index;
}

/// Who is calling, in which organization, with which role.
class OrgAccess {
  const OrgAccess({
    required this.userId,
    required this.orgId,
    required this.role,
  });

  final String userId;
  final String orgId;
  final Role role;

  bool get isAdmin => role.atLeast(Role.admin);
}

/// The signed-in user's id, from `Authorization: Bearer <access token>`.
String requireUserId(RequestContext context) {
  final header = context.request.headers['authorization'] ?? '';
  if (!header.toLowerCase().startsWith('bearer ')) throw const ApiError.unauthorized();
  final userId = context.read<AuthService>().tokens.verifyAccessToken(
    header.substring(7).trim(),
  );
  if (userId == null) throw const ApiError.unauthorized();
  return userId;
}

/// The caller's membership of the org named in the `X-Org-Id` header.
/// Every org-scoped endpoint starts here, so one org can never read
/// another org's data.
Future<OrgAccess> requireOrg(
  RequestContext context, {
  Role minRole = Role.inspector,
}) async {
  final userId = requireUserId(context);
  final orgId = requireUuid(
    context.request.headers['x-org-id'],
    'organization',
  );
  final row = await context.read<Db>().queryOne(
    'SELECT role FROM memberships WHERE org_id = @org AND user_id = @user',
    {'org': orgId, 'user': userId},
  );
  if (row == null) throw const ApiError.forbidden("You're not a member of this organization.");
  final role = Role.fromName(row['role'] as String);
  if (!role.atLeast(minRole)) throw const ApiError.forbidden();
  return OrgAccess(userId: userId, orgId: orgId, role: role);
}
