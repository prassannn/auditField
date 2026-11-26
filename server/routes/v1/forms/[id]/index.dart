import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET    /v1/forms/<id>               the draft (admins)
/// PUT    /v1/forms/<id> {definition}  save the draft (admins)
/// DELETE /v1/forms/<id>               archive (admins)
Future<Response> onRequest(RequestContext context, String id) async {
  final formId = requireUuid(id, 'checklist');
  final forms = context.read<FormService>();
  final access = await requireOrg(context, minRole: Role.admin);
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await forms.get(access, formId));
    case HttpMethod.put:
      final body = await readJsonObject(context);
      return ok(await forms.saveDraft(access, formId, body['definition']));
    case HttpMethod.delete:
      await forms.archive(access, formId);
      return noContent();
    default:
      throw const ApiError.methodNotAllowed();
  }
}
