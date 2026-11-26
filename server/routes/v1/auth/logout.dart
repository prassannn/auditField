import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/auth/logout  {refreshToken}: ends this session.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final body = await readJsonObject(context);
  await context.read<AuthService>().logout(requireString(body, 'refreshToken'));
  return noContent();
}
