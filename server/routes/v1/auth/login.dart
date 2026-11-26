import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/auth/login  {email, password}
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final body = await readJsonObject(context);
  final email = requireString(body, 'email', maxLength: 254);
  final guard = context.read<LoginGuard>();
  final ip = LoginGuard.clientIp(context, context.read<Config>());
  guard.check(ip, email); // too many tries → 429
  final session = await context.read<AuthService>().login(
    email: email,
    password: requireString(body, 'password', maxLength: 200),
  );
  guard.succeeded(ip, email);
  return ok(session);
}
