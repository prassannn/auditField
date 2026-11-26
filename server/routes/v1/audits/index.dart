import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/audits?status=submitted   newest first
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  final status = context.request.uri.queryParameters['status'];
  return ok(await context.read<AuditService>().list(access, status: status));
}
