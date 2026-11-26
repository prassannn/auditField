import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// DELETE /v1/members/<userId>   admins remove a member (not the owner)
Future<Response> onRequest(RequestContext context, String userId) async {
  if (context.request.method != HttpMethod.delete) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context, minRole: Role.admin);
  await context.read<OrgService>().removeMember(
    access,
    requireUuid(userId, 'user'),
  );
  return noContent();
}
