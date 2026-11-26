import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/auth/register  {email, password, name}
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final body = await readJsonObject(context);
  final email = requireString(body, 'email', maxLength: 254);
  // Same limiter: stops bulk account creation from one address.
  context.read<LoginGuard>().check(LoginGuard.clientIp(context, context.read<Config>()), email);
  final session = await context.read<AuthService>().register(
    email: email,
    password: requireString(body, 'password', maxLength: 200),
    name: requireString(body, 'name', maxLength: 100),
  );
  return created(session);
}
