import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/audits/<id>
/// PUT /v1/audits/<id> {formVersionId, siteId?, answers, evidence, startedAt, expectedUpdatedAt?}
///     creates or updates (the id is made by the phone).
Future<Response> onRequest(RequestContext context, String id) async {
  final auditId = requireUuid(id, 'audit');
  final audits = context.read<AuditService>();
  final access = await requireOrg(context);
  switch (context.request.method) {
    case HttpMethod.get:
      return ok(await audits.get(access, auditId));
    case HttpMethod.put:
      return ok(await audits.upsert(access, auditId, await readJsonObject(context)));
    default:
      throw const ApiError.methodNotAllowed();
  }
}
