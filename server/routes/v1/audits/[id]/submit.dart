import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// POST /v1/audits/<id>/submit {expectedUpdatedAt?, submittedAt?}
/// Validates and scores on the server. Repeating it is harmless.
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.post) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  return ok(
    await context.read<AuditService>().submit(
      access,
      requireUuid(id, 'audit'),
      await readJsonObject(context),
    ),
  );
}
