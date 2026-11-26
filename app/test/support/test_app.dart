import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/app.dart';
import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/auth/session_controller.dart';
import 'package:fieldaudit/features/shell/app_shell.dart';

import 'fake_server.dart';
import 'test_database.dart';

/// Starts the real app with a fake server and in-memory storage.
Future<ProviderContainer> pumpTestApp(
  WidgetTester tester, {
  required FakeServer server,
  MemoryKeyValueStore? storage,
  List<Override> overrides = const [],
}) async {
  server.handlers.putIfAbsent(
    'GET /v1/sync',
    () =>
        (_) => (200, emptySync),
  );
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWith((ref) {
        final db = testDatabase();
        ref.onDispose(db.close);
        return db;
      }),
      keyValueStoreProvider.overrideWithValue(storage ?? MemoryKeyValueStore()),
      apiBaseUrlProvider.overrideWithValue('http://fake'),
      httpAdapterProvider.overrideWithValue(server),
      connectivityChangesProvider.overrideWithValue(const Stream.empty()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const FieldAuditApp()),
  );
  await tester.pumpAndSettle();
  return container;
}
