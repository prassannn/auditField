import 'package:flutter/foundation.dart';

/// Where the API lives.
///
/// Override when building/running:
///   flutter run --dart-define=API_URL=http://192.168.1.11:8080
/// Defaults:
/// - a RELEASE web build is served by the API server itself, so it uses the
///   page's own origin (no CORS needed);
/// - everything else uses localhost:8080. On a USB-connected phone run
///   `adb reverse tcp:8080 tcp:8080` so the phone's localhost reaches the laptop.
String get apiBaseUrl {
  const fromBuild = String.fromEnvironment('API_URL');
  if (fromBuild.isNotEmpty) return fromBuild;
  if (kIsWeb && kReleaseMode) return Uri.base.origin;
  return 'http://localhost:8080';
}
