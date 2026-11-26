import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/auth/refresh  {refreshToken} → a NEW access + refresh token pair.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final body = await readJsonObject(context);
  return ok(
    await context.read<AuthService>().refresh(
      requireString(body, 'refreshToken'),
    ),
  );
}
