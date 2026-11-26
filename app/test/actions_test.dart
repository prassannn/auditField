import 'package:audit_core/audit_core.dart';
import 'package:dio/dio.dart' show FormData;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/actions/action_repository.dart';
import 'package:fieldaudit/features/audits/data/attachment_repository.dart';
import 'package:fieldaudit/features/audits/data/media_services.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/auth/session_controller.dart';
import 'package:fieldaudit/features/sync/sync_engine.dart';

import 'support/fake_media.dart';
import 'support/fake_server.dart';
import 'support/test_app.dart';
import 'support/test_database.dart';

ActionRow action({String? owner, String createdBy = 'u1', String status = 'open'}) => ActionRow(
  id: 'a1',
  orgId: 'org1',
  auditId: 'audit1',
  title: 'Fix it',
  priority: 'high',
  status: status,
  ownerId: owner,
  createdBy: createdBy,
  createdByName: 'Asha',
  updatedAt: DateTime(2026),
  dirty: false,
);

void main() {
  group('permissions mirror the server rules', () {
    test('the owner works on it but cannot check their own work', () {
      final p = ActionPermissions(action(owner: 'u1', createdBy: 'u1'), 'u1', OrgRole.inspector);
      expect((p.canWork, p.canVerify), (true, false));
    });
    test('whoever raised it checks it; others cannot', () {
      expect(ActionPermissions(action(owner: 'u2'), 'u1', OrgRole.inspector).canVerify, isTrue);
      expect(ActionPermissions(action(owner: 'u2'), 'u3', OrgRole.inspector).canVerify, isFalse);
    });
    test('admins can do everything', () {
      final p = ActionPermissions(action(owner: 'u1', createdBy: 'u1'), 'u1', OrgRole.admin);
      expect((p.canWork, p.canVerify, p.canEdit), (true, true, true));
    });
  });

  testWidgets('a failed question: photo + corrective action satisfy its requirements', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final server = FakeServer()
      ..on('GET /v1/auth/me', (_) => (200, meJson()))
      ..on(
        'GET /v1/members',
        (_) => (
          200,
          [
            {'userId': 'u1', 'name': 'Asha', 'email': 'asha@example.com', 'role': 'owner'},
            {'userId': 'u2', 'name': 'Meena', 'email': 'm@example.com', 'role': 'inspector'},
          ],
        ),
      )
      ..on(
        'GET /v1/sync',
        (_) => (
          200,
          {
            ...emptySync,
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
    await pumpTestApp(
      tester,
      server: server,
      storage: MemoryKeyValueStore(signedInStorage()),
      overrides: [mediaServicesProvider.overrideWithValue(FakeMediaServices())],
    );
    server.offline = true; // raising actions works offline too

    await tester.tap(find.text('Start audit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checklist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fire safety walk').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Start'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'No'));
    await tester.pumpAndSettle();
    expect(find.text('Failed: still needs a photo and a corrective action.'), findsOneWidget);

    await tester.tap(find.text('Photo').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Failed: still needs a corrective action.'), findsOneWidget);

    await tester.tap(find.text('Add corrective action'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextField, 'Clear the blocked fire exit.'),
      findsOneWidget,
      reason: 'prefilled',
    );
    await tester.tap(find.text('Save action'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Failed: still needs'), findsNothing);
    expect(
      find.text('Clear the blocked fire exit.'),
      findsOneWidget,
      reason: 'listed under the question',
    );

    // It's in the Actions tab ("All", since it has no owner).
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Clear the blocked fire exit.'), findsOneWidget);
    expect(find.text('Not uploaded'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  group('sync', () {
    late FakeServer server;
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      server = FakeServer()..on('GET /v1/sync', (_) => (200, emptySync));
      db = testDatabase();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore(signedInStorage())),
          apiBaseUrlProvider.overrideWithValue('http://fake'),
          httpAdapterProvider.overrideWithValue(server),
          currentOrgProvider.overrideWithValue(
            const OrgMembership(id: 'org1', name: 'Acme', role: OrgRole.inspector),
          ),
        ],
      );
      await db
          .into(db.correctiveActions)
          .insert(
            action(owner: 'u1').copyWith(
              dirty: true,
              pendingTransition: const Value('submitted'),
              pendingNote: const Value('Done'),
            ),
          );
      await container
          .read(attachmentRepositoryProvider)
          .add(
            orgId: 'org1',
            auditId: 'audit1',
            fieldId: 'exits_clear',
            kind: 'action_proof',
            bytes: tinyPng,
            mime: 'image/png',
            actionId: 'a1',
          );
    });
    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Map<String, Object?> serverAction(String status) => {
      'id': 'a1',
      'auditId': 'audit1',
      'fieldId': null,
      'title': 'Fix it',
      'description': null,
      'priority': 'high',
      'status': status,
      'ownerId': 'u1',
      'ownerName': 'Asha',
      'dueDate': null,
      'proofNote': status == 'submitted' ? 'Done' : null,
      'sendBackReason': null,
      'createdBy': 'u1',
      'createdByName': 'Asha',
      'updatedAt': '2026-11-25T12:00:00.000Z',
      'deletedAt': null,
    };

    test('push: details → proof photo → status change, then clean', () async {
      final proofId = (await container.read(attachmentRepositoryProvider).listForAction('a1'))
          .single
          .id;
      server
        ..on('PUT /v1/actions/a1', (_) => (200, serverAction('open')))
        ..on('PUT /v1/audits/audit1/attachments/$proofId', (r) {
          expect(Map.fromEntries((r.data as FormData).fields), {
            'fieldId': 'exits_clear',
            'kind': 'action_proof',
            'actionId': 'a1',
          });
          return (201, {'id': proofId});
        })
        ..on('POST /v1/actions/a1/transition', (r) {
          expect(r.data, {'to': 'submitted', 'note': 'Done'});
          return (200, serverAction('submitted'));
        });
      await container.read(syncEngineProvider.notifier).sync();

      expect(server.calls.where((c) => !c.startsWith('GET')), [
        'PUT /v1/actions/a1',
        'PUT /v1/audits/audit1/attachments/$proofId',
        'POST /v1/actions/a1/transition',
      ]);
      final row = await db.select(db.correctiveActions).getSingle();
      expect((row.status, row.dirty, row.pendingTransition), ('submitted', false, null));
    });

    test('the OWNER (not the creator) sends only proof + status, never the details', () async {
      // Bug found on a real phone: the details upload was refused (403) and
      // blocked the owner's work. Now an owner never sends details.
      await db
          .update(db.correctiveActions)
          .write(
            const CorrectiveActionsCompanion(
              createdBy: Value('u9'),
              serverUpdatedAt: Value('2026-11-25T10:00:00.000Z'),
            ),
          );
      final proofId = (await container.read(attachmentRepositoryProvider).listForAction('a1'))
          .single
          .id;
      server
        ..on('GET /v1/auth/me', (_) => (200, meJson())) // signed in as u1 = the owner
        ..on(
          'PUT /v1/actions/a1',
          (_) => (
            403,
            {
              'error': {'code': 'forbidden', 'message': 'No.'},
            },
          ),
        )
        ..on('PUT /v1/audits/audit1/attachments/$proofId', (_) => (201, <String, Object?>{}))
        ..on('POST /v1/actions/a1/transition', (_) => (200, serverAction('submitted')));
      await container.read(sessionProvider.future);
      await container.read(syncEngineProvider.notifier).sync();

      expect(server.calls, isNot(contains('PUT /v1/actions/a1')));
      expect(
        server.calls,
        containsAllInOrder([
          'PUT /v1/audits/audit1/attachments/$proofId',
          'POST /v1/actions/a1/transition',
        ]),
      );
      final row = await db.select(db.correctiveActions).getSingle();
      expect((row.status, row.dirty, row.syncError), ('submitted', false, null));
    });

    test('a refused status change goes back to the server state, with the reason', () async {
      server
        ..on('PUT /v1/actions/a1', (_) => (200, serverAction('open')))
        ..on(
          'POST /v1/actions/a1/transition',
          (_) => (
            403,
            {
              'error': {'code': 'forbidden', 'message': 'Only the owner can submit proof.'},
            },
          ),
        )
        ..on('GET /v1/actions/a1', (_) => (200, serverAction('open')));
      final proofId = (await container.read(attachmentRepositoryProvider).listForAction('a1'))
          .single
          .id;
      server.on('PUT /v1/audits/audit1/attachments/$proofId', (_) => (201, <String, Object?>{}));
      await container.read(syncEngineProvider.notifier).sync();
      final row = await db.select(db.correctiveActions).getSingle();
      expect((row.status, row.syncError), ('open', 'Only the owner can submit proof.'));
      expect(row.pendingTransition, isNull);
    });
  });
}
