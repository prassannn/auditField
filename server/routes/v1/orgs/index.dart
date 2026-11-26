import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET  /v1/orgs          my organizations (with my role in each)
/// POST /v1/orgs {name}   create one; I become its owner
Future<Response> onRequest(RequestContext context) async {
  final userId = requireUserId(context);
  final orgs = context.read<OrgService>();
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await orgs.listForUser(userId));
    case HttpMethod.post:
      final body = await readJsonObject(context);
      return created(
        await orgs.create(userId, requireString(body, 'name', maxLength: 100)),
      );
    default:
      throw const ApiError.methodNotAllowed();
  }
}
