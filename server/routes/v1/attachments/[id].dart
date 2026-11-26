import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/attachments/<id>   the image itself (same permissions as its audit)
Future<Response> onRequest(RequestContext context, String id) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  final (bytes, mime) = await context.read<AuditService>().readAttachment(
    access,
    requireUuid(id, 'file'),
  );
  return Response.bytes(
    body: bytes,
    headers: {'content-type': mime, 'cache-control': 'private, max-age=86400'},
  );
}
