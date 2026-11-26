import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';

import 'support/fake_server.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('start an audit offline, fix the errors, submit, see the grade', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final server = FakeServer()
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on(
        'GET /v1/sync',
        (_) => (
          200,
          {
            'serverTime': '2026-11-25T10:00:00.000Z',
            'sites': [
              {'id': 's1', 'name': 'Main kitchen', 'address': null, 'deletedAt': null},
            ],
            'forms': [
              {
                'formId': 'f2',
                'title': 'Kitchen hygiene',
                'versionId': 'v1',
                'version': 1,
                'definition': kitchenHygieneFormJson,
                'publishedAt': '2026-11-25T09:00:00.000Z',
                'archived': false,
              },
            ],
          },
        ),
      );
    final container = await pumpTestApp(
      tester,
      server: server,
      storage: MemoryKeyValueStore(signedInStorage()),
    );
    // From here on, no network at all: the audit is done offline.
    server.offline = true;

    await tester.tap(find.text('Start audit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checklist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kitchen hygiene').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Site (optional)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Main kitchen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await tester.pumpAndSettle();

    expect(find.text('Main kitchen'), findsOneWidget, reason: 'site shown in the title');
    expect(find.text('0 of 5 answered'), findsOneWidget);

    // Submit too early → the two required questions are flagged.
    await tester.tap(find.text('Submit audit'));
    await tester.pumpAndSettle();
    expect(find.text('2 questions need attention.'), findsOneWidget);
    expect(find.text('This question is required.'), findsNWidgets(2));

    // Fix them: the messages disappear live.
    await tester.enterText(find.byType(TextField).at(0), '3'); // chiller
    await tester.enterText(find.byType(TextField).at(1), '-20'); // freezer
    await tester.tap(find.widgetWithText(ChoiceChip, 'Compliant'));
    await tester.pumpAndSettle();
    expect(find.text('This question is required.'), findsNothing);

    await tester.tap(find.text('Submit audit'));
    await tester.pumpAndSettle();
    expect(find.text('Submit this audit?'), findsOneWidget);
    expect(find.text('Grade: Excellent'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Submit audit'), findsNothing, reason: 'read-only now');
    expect(find.text('Waiting to upload'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Excellent'), findsOneWidget);

    // A sync finishes while the screen is open (it marks the row as
    // uploaded). The OPEN screen must follow the database: this was a real
    // bug, found in the browser, where it kept saying "Waiting to upload".
    final db = container.read(appDatabaseProvider);
    await db
        .update(db.audits)
        .write(
          const AuditsCompanion(
            dirty: Value(false),
            serverUpdatedAt: Value('2026-11-25T12:00:01.000Z'),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('Uploaded'), findsOneWidget);

    // Back on the list it's under "Submitted".
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Submitted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1)); // let any autosave timer finish
  });
}
