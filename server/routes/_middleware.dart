import 'dart:async';
import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:sentry/sentry.dart';
import 'package:server/server.dart';

import '../main.dart' as app;

/// Runs around EVERY request (outermost listed last):
/// 1. CORS headers, so the web app on another origin may call the API
/// 2. turning ApiError (and unexpected crashes) into JSON responses
/// 3. making Config, Db and the services available via `context.read<T>()`
Handler middleware(Handler handler) {
  return handler.use(_provideServices).use(_errorsAsJson).use(_cors);
}

Handler _provideServices(Handler handler) =>
    (context) => handler(
      context
          .provide<Config>(() => app.config)
          .provide<Db>(() => app.db)
          .provide<LoginGuard>(() => app.loginGuard)
          .provide<AuthService>(() => AuthService(app.db, app.config))
          .provide<OrgService>(() => OrgService(app.db))
          .provide<SiteService>(() => SiteService(app.db))
          .provide<FormService>(() => FormService(app.db))
          .provide<SyncService>(() => SyncService(app.db))
          .provide<AuditService>(() => AuditService(app.db, DiskFileStore(app.config.storageDir)))
          .provide<ActionService>(() => ActionService(app.db))
          .provide<ReportService>(() => ReportService(app.db)),
    );

Handler _errorsAsJson(Handler handler) => (context) async {
  try {
    return await handler(context);
  } on ApiError catch (e) {
    return e.toResponse();
  } on Object catch (e, stack) {
    // Reported to Sentry when configured (a no-op otherwise).
    unawaited(Sentry.captureException(e, stackTrace: stack));
    // Log the details for us; never send internals to the client.
    stderr.writeln(
      'Unhandled error on ${context.request.method.value} ${context.request.uri}: $e\n$stack',
    );
    return const ApiError(
      500,
      'server_error',
      'Something went wrong. Please try again.',
    ).toResponse();
  }
};

const _corsHeaders = {
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type, X-Org-Id',
  'Access-Control-Max-Age': '600',
};

Handler _cors(Handler handler) => (context) async {
  final origin = context.request.headers['origin'];
  final allowed = origin != null && app.config.isOriginAllowed(origin);
  final headers = allowed
      ? {
          ..._corsHeaders,
          'Access-Control-Allow-Origin': origin,
          'Vary': 'Origin',
        }
      : const <String, String>{};
  // The browser's "preflight" question: may I send this request?
  if (context.request.method == HttpMethod.options) {
    return Response(statusCode: allowed ? 204 : 403, headers: headers);
  }
  final response = await handler(context);
  return headers.isEmpty ? response : response.copyWith(headers: {...response.headers, ...headers});
};
