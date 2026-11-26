// Regression tests for problems found while testing on a real phone.
import 'package:audit_core/audit_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/router.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/audits/form_view/field_input.dart';

import 'actions_test.dart' show action;
import 'support/fake_server.dart';
import 'support/test_app.dart';

void main() {
  testWidgets('a screen reader hears the question together with its input', (tester) async {
    final handle = tester.ensureSemantics();
    final field = AuditField.fromJson({
      'id': 'chiller',
      'type': 'short_text',
      'label': 'Walk-in chiller',
      'required': true,
    });
    final choice = AuditField.fromJson({
      'id': 'pests',
      'type': 'dropdown',
      'label': 'Signs of pests',
      'options': [
        {'id': 'none', 'label': 'None seen'},
        {'id': 'droppings', 'label': 'Droppings'},
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              FieldInput(field: field, value: null, onChanged: (_) {}),
              FieldInput(field: choice, value: null, onChanged: (_) {}),
            ],
          ),
        ),
      ),
    );

    // Before: the text box was announced as just "edit box".
    expect(
      tester.getSemantics(find.byType(TextField)),
      matchesSemantics(
        label: 'Walk-in chiller, required',
        isTextField: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
        hasEnabledState: true,
        isEnabled: true,
      ),
    );
    // Choices stay separate buttons (not merged into one blob).
    expect(find.bySemanticsLabel('None seen'), findsOneWidget);
    expect(find.bySemanticsLabel('Droppings'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('proof photos are frozen once the action is sent for checking', (tester) async {
    final server = FakeServer()..on('GET /v1/auth/me', (_) => (200, meJson()));
    final container = await pumpTestApp(
      tester,
      server: server,
      storage: MemoryKeyValueStore(signedInStorage()),
    );
    final db = container.read(appDatabaseProvider);
    // The checker (u1 is an owner of the org) opens an action waiting for check.
    await db.into(db.correctiveActions).insert(action(owner: 'u2', status: 'submitted'));

    container.read(routerProvider).go('/action/a1');
    await tester.pumpAndSettle();
    expect(find.text('Approve: it is fixed'), findsOneWidget);
    expect(find.text('Photo'), findsNothing, reason: 'no "add photo" while it waits for check');
  });
}
