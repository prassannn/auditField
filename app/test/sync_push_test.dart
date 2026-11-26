import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:dio/dio.dart' show FormData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/audits/data/attachment_repository.dart';
import 'package:fieldaudit/features/audits/data/audit_repository.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/auth/session_controller.dart';
import 'package:fieldaudit/features/forms/form_providers.dart';
import 'package:fieldaudit/features/sync/sync_engine.dart';

import 'support/fake_media.dart';
import 'support/fake_server.dart';
import 'support/test_database.dart';

void main() {
  late FakeServer server;
  late AppDatabase db;
  late ProviderContainer container;
  late AuditRepository audits;

  final kitchen = LocalForm(
    FormRow(
      formId: 'f1',
      orgId: 'org1',
      versionId: 'v1',
      version: 1,
      title: 'Kitchen hygiene',
      definition: jsonEncode(kitchenHygieneFormJson),
      publishedAt: DateTime(2026),
    ),
  );
  const user = AppUser(id: 'u1', email: 'a@b.co', name: 'Asha');

  Map<String, Object?> serverAudit(
    String id, {
    String status = 'in_progress',
    String updatedAt = '2026-11-25T10:00:00.000Z',
  }) => {
    'id': id,
    'formId': 'f1',
    'formVersionId': 'v1',
    'formTitle': 'Kitchen hygiene',
    'definition': kitchenHygieneFormJson,
    'siteId': null,
    'siteName': null,
    'status': status,
    'answers': {'chiller': 4},
    'evidence': <String, Object?>{},
    'scorePercent': status == 'submitted' ? 100.0 : null,
    'gradeLabel': status == 'submitted' ? 'Excellent' : null,
    'gradeColor': status == 'submitted' ? '#15803d' : null,
    'autoFailed': false,
    'createdBy': 'u2',
    'createdByName': 'Ravi',
    'startedAt': '2026-11-25T08:00:00.000Z',
    'submittedAt': status == 'submitted' ? '2026-11-25T09:00:00.000Z' : null,
    'updatedAt': updatedAt,
    'deletedAt': null,
  };

  setUp(() {
    server = FakeServer()..on('GET /v1/sync', (_) => (200, emptySync));
    db = testDatabase();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore(signedInStorage())),
        apiBaseUrlProvider.overrideWithValue('http://fake'),
        httpAdapterProvider.overrideWithValue(server),
        currentOrgProvider.overrideWithValue(
          const OrgMembership(id: 'org1', name: 'Acme', role: OrgRole.owner),
        ),
      ],
    );
    audits = container.read(auditRepositoryProvider);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> sync() => container.read(syncEngineProvider.notifier).sync();
  Future<AuditRow> row(String id) =>
      (db.select(db.audits)..where((t) => t.id.equals(id))).getSingle();

  test('a submitted audit uploads: answers → photo → submit, then is clean', () async {
    final id = await audits.start(orgId: 'org1', form: kitchen, user: user);
    final photo = await container
        .read(attachmentRepositoryProvider)
        .add(
          orgId: 'org1',
          auditId: id,
          fieldId: 'chiller',
          kind: 'photo',
          bytes: tinyPng,
          mime: 'image/png',
        );
    await audits.saveWork(
      id,
      answers: {'chiller': 3, 'surfaces': 'Compliant'},
      evidence: {
        'chiller': FieldEvidence(photoAttachmentIds: [photo]),
      },
    );
    await audits.submit(id);

    server
      ..on('PUT /v1/audits/$id', (r) {
        final body = r.data as Map;
        expect(body.containsKey('expectedUpdatedAt'), isFalse, reason: 'first upload');
        expect((body['answers'] as Map)['chiller'], 3);
        return (200, {...serverAudit(id), 'updatedAt': '2026-11-25T10:00:00.000Z'});
      })
      ..on('PUT /v1/audits/$id/attachments/$photo', (r) {
        final form = r.data as FormData;
        expect(Map.fromEntries(form.fields), {'fieldId': 'chiller', 'kind': 'photo'});
        expect(form.files.single.value.contentType.toString(), 'image/png');
        return (201, {'id': photo});
      })
      ..on('POST /v1/audits/$id/submit', (r) {
        expect((r.data as Map)['expectedUpdatedAt'], '2026-11-25T10:00:00.000Z');
        return (200, serverAudit(id, status: 'submitted', updatedAt: '2026-11-25T10:00:01.000Z'));
      });
    await sync();

    expect(server.calls.take(3), [
      'PUT /v1/audits/$id',
      'PUT /v1/audits/$id/attachments/$photo',
      'POST /v1/audits/$id/submit',
    ]);
    final after = await row(id);
    expect(
      (after.dirty, after.serverUpdatedAt, after.syncError),
      (false, '2026-11-25T10:00:01.000Z', null),
    );
    expect((await db.select(db.attachments).getSingle()).uploaded, isTrue);
    expect(await container.read(syncEngineProvider.notifier).pendingCount(), 0);
  });

  test('conflict: recorded, skipped by later syncs, then "keep mine" uploads', () async {
    final id = await audits.start(orgId: 'org1', form: kitchen, user: user);
    var puts = 0;
    server.on('PUT /v1/audits/$id', (r) {
      puts++;
      if ((r.data as Map)['expectedUpdatedAt'] != '2026-11-25T11:00:00.000Z') {
        return (
          409,
          {
            'error': {'code': 'conflict', 'message': 'Changed elsewhere.'},
          },
        );
      }
      return (200, serverAudit(id, updatedAt: '2026-11-25T11:00:05.000Z'));
    });
    await sync();
    expect((await row(id)).syncError, 'conflict');
    expect((await row(id)).dirty, isTrue);

    await sync();
    expect(puts, 1, reason: 'a conflicted audit waits for the inspector');

    server.on(
      'GET /v1/audits/$id',
      (_) => (200, serverAudit(id, updatedAt: '2026-11-25T11:00:00.000Z')),
    );
    await container.read(syncEngineProvider.notifier).keepMine(id);
    final after = await row(id);
    expect((after.syncError, after.dirty), (null, false));
  });

  test('losing the signal halfway: the audit stays waiting, nothing is lost', () async {
    final id = await audits.start(orgId: 'org1', form: kitchen, user: user);
    await audits.saveWork(id, answers: {'chiller': 3}, evidence: {});
    server.offline = true;
    await sync();
    expect(container.read(syncEngineProvider).phase, SyncPhase.failed);
    expect((await row(id)).dirty, isTrue);
    expect((await audits.get(id))!.answers['chiller'], 3);
  });

  test('pull: new server audits arrive; local unsent work is never overwritten', () async {
    final mine = await audits.start(orgId: 'org1', form: kitchen, user: user);
    await audits.saveWork(mine, answers: {'chiller': 2}, evidence: {});
    server
      ..on(
        'PUT /v1/audits/$mine',
        (_) => (
          503,
          {
            'error': {'code': 'down', 'message': 'Maintenance'},
          },
        ),
      )
      ..on(
        'GET /v1/sync',
        (_) => (
          200,
          {
            ...emptySync,
            'audits': [serverAudit('remote-1', status: 'submitted'), serverAudit(mine)],
            'attachments': [
              {
                'id': 'att-1',
                'auditId': 'remote-1',
                'fieldId': 'chiller',
                'kind': 'photo',
                'mime': 'image/jpeg',
                'size': 10,
              },
            ],
          },
        ),
      );
    await sync();

    final remote = await row('remote-1');
    expect((remote.createdByName, remote.gradeLabel, remote.dirty), ('Ravi', 'Excellent', false));
    expect((await audits.get(mine))!.answers['chiller'], 2, reason: 'local unsent edits win');
    expect((await row(mine)).syncError, 'Maintenance');
    final file = await (db.select(db.attachments)..where((t) => t.id.equals('att-1'))).getSingle();
    expect(file.bytes, isEmpty, reason: 'details only; downloaded when viewed');
  });

  test('already submitted elsewhere: the server copy wins', () async {
    final id = await audits.start(orgId: 'org1', form: kitchen, user: user);
    server.on(
      'PUT /v1/audits/$id',
      (_) => (
        409,
        {
          'error': {
            'code': 'already_submitted',
            'message': 'Done.',
            'details': serverAudit(id, status: 'submitted'),
          },
        },
      ),
    );
    await sync();
    final after = await row(id);
    expect((after.status, after.dirty, after.gradeLabel), ('submitted', false, 'Excellent'));
  });
}
