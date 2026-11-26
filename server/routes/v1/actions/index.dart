import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/actions?status=open
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  return ok(
    await context.read<ActionService>().list(
      access,
      status: context.request.uri.queryParameters['status'],
    ),
  );
}
