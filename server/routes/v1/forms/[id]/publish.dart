import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/forms/<id>/publish   freeze the draft as a new version (admins)
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context, minRole: Role.admin);
  return ok(await context.read<FormService>().publish(access, requireUuid(id, 'checklist')));
}
