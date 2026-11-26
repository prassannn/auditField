import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/router.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';

import 'reports_test.dart' show submittedAudit;
import 'support/fake_server.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('an audit opened DIRECTLY (no history) still has a working Back', (tester) async {
    // Found on a real phone: after an update the app reopened on a detail
    // screen with nothing behind it, and Back did nothing.
    final server = FakeServer()..on('GET /v1/auth/me', (_) => (200, meJson()));
    final container = await pumpTestApp(
      tester,
      server: server,
      storage: MemoryKeyValueStore(signedInStorage()),
    );
    final db = container.read(appDatabaseProvider);
    await db.into(db.audits).insert(submittedAudit(id: 'a1'));

    container.read(routerProvider).go('/audit/a1'); // go = replace, not push
    await tester.pumpAndSettle();
    expect(find.text('Fire safety walk'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Start audit'), findsOneWidget, reason: 'back on the Audits tab');
  });
}
