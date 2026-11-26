import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/actions/<id>/transition {to: in_progress|submitted|done, note?}
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  return ok(
    await context.read<ActionService>().transition(
      access,
      requireUuid(id, 'action'),
      await readJsonObject(context),
    ),
  );
}
