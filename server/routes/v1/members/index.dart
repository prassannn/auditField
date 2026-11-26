import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET  /v1/members                 members of the current org (X-Org-Id)
/// POST /v1/members {email, role}   admins add an existing account
Future<Response> onRequest(RequestContext context) async {
  final orgs = context.read<OrgService>();
  switch (context.request.method) {
    case HttpMethod.get:
      final access = await requireOrg(context);
      return ok(await orgs.members(access.orgId));
    case HttpMethod.post:
      final access = await requireOrg(context, minRole: Role.admin);
      final body = await readJsonObject(context);
      final roleName = optionalString(body, 'role') ?? 'inspector';
      final role =
          Role.values.where((r) => r.name == roleName).firstOrNull ??
          (throw const ApiError.badRequest(
            'role must be "admin" or "inspector".',
          ));
      return created(
        await orgs.addMember(access, requireString(body, 'email'), role),
      );
    default:
      throw const ApiError.methodNotAllowed();
  }
}
