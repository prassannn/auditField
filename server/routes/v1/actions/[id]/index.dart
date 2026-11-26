import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/actions/<id>
/// PUT /v1/actions/<id> {auditId, fieldId?, title, description?, priority, ownerId?, dueDate?, expectedUpdatedAt?}
Future<Response> onRequest(RequestContext context, String id) async {
  final actionId = requireUuid(id, 'action');
  final actions = context.read<ActionService>();
  final access = await requireOrg(context);
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await actions.get(access, actionId));
    case HttpMethod.put:
      return ok(await actions.upsert(access, actionId, await readJsonObject(context)));
    default:
      throw const ApiError.methodNotAllowed();
  }
}
