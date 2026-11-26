import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/form-versions/<id>   one exact published version
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  return ok(await context.read<FormService>().version(access, requireUuid(id, 'version')));
}
