import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/auth/me: the signed-in user and their organizations.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final userId = requireUserId(context);
  final user = await context.read<Db>().queryOne(
    'SELECT id, email, name FROM users WHERE id = @id',
    {'id': userId},
  );
  if (user == null) throw const ApiError.unauthorized();
  return ok({
    ...user,
    'orgs': await context.read<OrgService>().listForUser(userId),
  });
}
