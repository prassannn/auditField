import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/forms/samples   admins add the example checklists (published).
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context, minRole: Role.admin);
  return created(await context.read<FormService>().installSamples(access));
}
