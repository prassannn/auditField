import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET  /v1/forms                 checklists (inspectors: published only)
/// POST /v1/forms {definition?}   admins create a draft
Future<Response> onRequest(RequestContext context) async {
  final forms = context.read<FormService>();
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await forms.list(await requireOrg(context)));
    case HttpMethod.post:
      final access = await requireOrg(context, minRole: Role.admin);
      final body = await readJsonObject(context);
      return created(await forms.create(access, body['definition']));
    default:
      throw const ApiError.methodNotAllowed();
  }
}
