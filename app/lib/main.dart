import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';

/// Crash reporting is OFF unless a Sentry key is given at build time:
///   flutter build apk --dart-define=SENTRY_DSN=https://…@….ingest.sentry.io/…
const sentryDsn = String.fromEnvironment('SENTRY_DSN');

Future<void> main() async {
  // On the web, show pushed screens (e.g. an audit) in the address bar too,
  // so refreshing the page or sharing the link opens the same screen.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  const app = ProviderScope(child: FieldAuditApp());
  if (sentryDsn.isEmpty) {
    runApp(app);
    return;
  }
  await SentryFlutter.init(
    (options) => options
      ..dsn = sentryDsn
      ..environment = kReleaseMode ? 'production' : 'development'
      ..sendDefaultPii =
          false // never send names, emails or IP addresses
      ..tracesSampleRate = 0.2,
    appRunner: () => runApp(app),
  );
}
