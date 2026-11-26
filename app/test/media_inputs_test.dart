import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/audits/conduct_controller.dart';
import 'package:fieldaudit/features/audits/data/audit_repository.dart';
import 'package:fieldaudit/features/audits/data/media_services.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/forms/form_providers.dart';

import 'dart:convert';

import 'support/fake_media.dart';
import 'support/fake_server.dart';
import 'support/test_app.dart';
import 'support/test_database.dart';

Map<String, Object?> syncWith(Map<String, Object?> formJson, String title) => {
  'serverTime': '2026-11-25T10:00:00.000Z',
  'sites': <Object>[],
  'forms': [
    {
      'formId': 'f-$title',
      'title': title,
      'versionId': 'v1',
      'version': 1,
      'definition': formJson,
      'publishedAt': '2026-11-25T09:00:00.000Z',
      'archived': false,
    },
  ],
};

Future<void> startAudit(WidgetTester tester, String title) async {
  await tester.tap(find.text('Start audit'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Checklist'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title).last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Start'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {});

  testWidgets('a failed answer: photo requirement satisfied by taking a photo', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final media = FakeMediaServices();
    final server = FakeServer()
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on('GET /v1/sync', (_) => (200, syncWith(fireSafetyFormJson, 'Fire safety walk')));
    await pumpTestApp(
      tester,
      server: server,
      storage: MemoryKeyValueStore(signedInStorage()),
      overrides: [mediaServicesProvider.overrideWithValue(media)],
    );
    await startAudit(tester, 'Fire safety walk');

    await tester.tap(find.widgetWithText(ChoiceChip, 'No'));
    await tester.pumpAndSettle();
    expect(find.text('Failed: still needs a photo and a corrective action.'), findsOneWidget);

    await tester.tap(find.text('Submit audit'));
    await tester.pumpAndSettle();
    expect(
      find.text('This answer failed — add a photo and a corrective action before submitting.'),
      findsOneWidget,
    );

    // Take a photo: the message updates live to only the missing action.
    await tester.tap(find.text('Photo').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    expect(media.photosTaken, 1);
    expect(find.byTooltip('Remove photo'), findsOneWidget);
    expect(
      find.text('This answer failed — add a corrective action before submitting.'),
      findsOneWidget,
    );

    // GPS question.
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('12.9716, 77.5946  (±8 m)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('barcode can be typed when there is no camera', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final server = FakeServer()
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on('GET /v1/sync', (_) => (200, syncWith(kitchenHygieneFormJson, 'Kitchen hygiene')));
    await pumpTestApp(tester, server: server, storage: MemoryKeyValueStore(signedInStorage()));
    await startAudit(tester, 'Kitchen hygiene');

    // The barcode question is in the follow-up section: make it appear.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Non-compliant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Type it'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' LOG-2026-11 ');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Chip, 'LOG-2026-11'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  test('signatures: a new one replaces the old; clearing removes it', () async {
    final db = testDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
      ],
    );
    addTearDown(container.dispose);
    final form = LocalForm(
      FormRow(
        formId: 'f1',
        orgId: 'org1',
        versionId: 'v1',
        version: 1,
        title: 'Fire',
        definition: jsonEncode(fireSafetyFormJson),
        publishedAt: DateTime(2026),
      ),
    );
    final id = await container
        .read(auditRepositoryProvider)
        .start(
          orgId: 'org1',
          form: form,
          user: const AppUser(id: 'u', email: 'e', name: 'N'),
        );
    final sub = container.listen(conductControllerProvider(id), (_, _) {});
    addTearDown(sub.close);
    await container.read(conductControllerProvider(id).future);
    final controller = container.read(conductControllerProvider(id).notifier);
    final field = form.definition.inputFields.firstWhere((r) => r.field.id == 'signature').field;

    await controller.setSignature(field, tinyPng);
    final first = container.read(conductControllerProvider(id)).value!.answers['signature'];
    await controller.setSignature(field, tinyPng);
    final second = container.read(conductControllerProvider(id)).value!.answers['signature'];
    expect(second, isNot(first));
    expect(await db.select(db.attachments).get(), hasLength(1), reason: 'old one deleted');

    await controller.setSignature(field, null);
    expect(
      container.read(conductControllerProvider(id)).value!.answers.containsKey('signature'),
      isFalse,
    );
    expect(await db.select(db.attachments).get(), isEmpty);
  });
}
