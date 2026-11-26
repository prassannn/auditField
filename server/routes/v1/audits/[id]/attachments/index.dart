import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/audits/<id>/attachments   file details (no bytes)
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  return ok(await context.read<AuditService>().attachmentsOf(access, requireUuid(id, 'audit')));
}
