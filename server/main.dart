import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:sentry/sentry.dart';
import 'package:server/server.dart';

/// Custom entry point. Dart Frog calls `init` ONCE when the server starts
/// (open the database, apply migrations), then `run` to start serving.
late final Config config;
late final Db db;

/// One per server process (its counters live in memory).
final loginGuard = LoginGuard();

Future<void> init(InternetAddress ip, int port) async {
  config = Config.fromEnvironment();
  // Error reporting is OFF unless SENTRY_DSN is set.
  final dsn = Platform.environment['SENTRY_DSN'] ?? '';
  if (dsn.isNotEmpty) {
    await Sentry.init(
      (options) => options
        ..dsn = dsn
        ..environment = config.isProduction ? 'production' : 'development'
        ..sendDefaultPii = false,
    );
  }
  db = Db.open(config);
  final applied = await migrate(db);
  if (applied.isNotEmpty) stdout.writeln('Applied migrations: ${applied.join(', ')}');
  // First start of a pilot server: SEED_DEMO=true adds demo data once.
  if (Platform.environment['SEED_DEMO'] == 'true') {
    final login = await seedDemo(db, config, password: Platform.environment['SEED_PASSWORD']);
    if (login != null) {
      stdout.writeln(
        'Demo data added: ${login['admin']} / ${login['inspector']}, password ${login['password']}',
      );
    }
  }
}

Future<HttpServer> run(Handler handler, InternetAddress ip, int port) =>
    serve(handler.use(_headers), ip, port);

/// Files that must be re-checked on every visit, so a new deploy of the
/// web app is picked up (the rest are cached by the service worker).
const _alwaysRevalidate = {
  '/',
  '/index.html',
  '/flutter_bootstrap.js',
  '/sw.js',
  '/manifest.json',
  '/version.json',
};

Handler _headers(Handler handler) => (context) async {
  final response = await handler(context);
  final path = context.request.uri.path;
  return response.copyWith(
    headers: {
      ...response.headers,
      'referrer-policy': 'same-origin',
      if (_alwaysRevalidate.contains(path)) 'cache-control': 'no-cache',
    },
  );
};
