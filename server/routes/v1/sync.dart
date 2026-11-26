import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/sync?since=<serverTime from the last sync>
/// Everything the phone needs offline that changed since then.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  final sinceText = context.request.uri.queryParameters['since'];
  final since = sinceText == null ? null : DateTime.tryParse(sinceText);
  if (sinceText != null && since == null) throw const ApiError.badRequest('Invalid "since".');
  return ok(await context.read<SyncService>().pull(access, since));
}
