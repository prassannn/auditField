import 'package:audit_core/audit_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/storage/key_value_store.dart';

import 'support/fake_server.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('a synced checklist previews with live conditions and auto-fail', (tester) async {
    // A tall phone-shaped screen, so the whole form is built (lists only
    // build what's visible).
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
            'sites': <Object>[],
            'forms': [
              {
                'formId': 'f1',
                'title': 'Fire safety walk',
                'versionId': 'v1',
                'version': 1,
                'definition': fireSafetyFormJson,
                'publishedAt': '2026-11-25T09:00:00.000Z',
                'archived': false,
              },
            ],
          },
        ),
      );
    await pumpTestApp(tester, server: server, storage: MemoryKeyValueStore(signedInStorage()));

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checklists'));
    await tester.pumpAndSettle();
    expect(find.text('Version 1 · 8 questions'), findsOneWidget);

    await tester.tap(find.text('Fire safety walk'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 5 answered'), findsOneWidget);
    expect(find.textContaining('Which exit was blocked?'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'No'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Which exit was blocked?'),
      findsOneWidget,
      reason: 'the follow-up appears',
    );
    expect(find.text('1 of 6 answered'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Fail'), findsOneWidget, reason: 'the grade badge');
    expect(find.textContaining('Auto-fail: Are all fire exits clear'), findsOneWidget);

    // Change the answer: the follow-up and the auto-fail go away.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Yes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Which exit was blocked?'), findsNothing);
    expect(find.textContaining('Auto-fail'), findsNothing);
  });
}
