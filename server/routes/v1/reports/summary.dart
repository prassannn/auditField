import 'package:dart_frog/dart_frog.dart';
import 'package:server/server.dart';

/// GET /v1/reports/summary?days=30
/// Inspectors get their own figures; admins the whole organization's.
Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.get) throw const ApiError.methodNotAllowed();
  final access = await requireOrg(context);
  final days = int.tryParse(context.request.uri.queryParameters['days'] ?? '') ?? 30;
  if (days < 1 || days > 366) throw const ApiError.badRequest('"days" must be 1–366.');
  return ok(await context.read<ReportService>().summary(access, days: days));
}
