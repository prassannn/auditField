import 'package:audit_core/audit_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/auth/session_controller.dart';
import 'package:fieldaudit/features/sync/sync_engine.dart';

import 'support/fake_server.dart';
import 'support/test_database.dart';

void main() {
  late FakeServer server;
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    server = FakeServer();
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
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Map<String, Object?> formJson({bool archived = false}) => {
    'formId': 'f1',
    'title': 'Fire safety walk',
    'versionId': 'v1',
    'version': 1,
    'definition': fireSafetyFormJson,
    'publishedAt': '2026-11-25T09:00:00.000Z',
    'archived': archived,
  };

  test('first sync downloads everything and remembers the server time', () async {
    server.on('GET /v1/sync', (r) {
      expect(r.queryParameters, isEmpty, reason: 'first time: no "since"');
      return (
        200,
        {
          'serverTime': '2026-11-25T10:00:00.000Z',
          'sites': [
            {'id': 's1', 'name': 'Main kitchen', 'address': null, 'deletedAt': null},
          ],
          'forms': [formJson()],
        },
      );
    });
    await container.read(syncEngineProvider.notifier).sync();

    expect(container.read(syncEngineProvider).phase, SyncPhase.idle);
    expect((await db.select(db.sites).get()).single.name, 'Main kitchen');
    final form = (await db.select(db.forms).get()).single;
    expect((form.title, form.version, form.orgId), ('Fire safety walk', 1, 'org1'));
    expect(await db.readKv('sync.org1.since'), '2026-11-25T10:00:00.000Z');
  });

  test('next sync sends "since" and applies tombstones', () async {
    await db.writeKv('sync.org1.since', '2026-11-25T10:00:00.000Z');
    await db.into(db.sites).insert(SitesCompanion.insert(id: 's1', orgId: 'org1', name: 'Old'));
    server.on('GET /v1/sync', (r) {
      expect(r.queryParameters['since'], '2026-11-25T10:00:00.000Z');
      return (
        200,
        {
          'serverTime': '2026-11-25T11:00:00.000Z',
          'sites': [
            {'id': 's1', 'name': 'Old', 'deletedAt': '2026-11-25T10:30:00.000Z'},
          ],
          'forms': [formJson(archived: true)],
        },
      );
    });
    await container.read(syncEngineProvider.notifier).sync();
    expect(await db.select(db.sites).get(), isEmpty);
    expect(await db.select(db.forms).get(), isEmpty);
  });

  test('offline: the sync fails politely and keeps the old data', () async {
    await db.into(db.sites).insert(SitesCompanion.insert(id: 's1', orgId: 'org1', name: 'Kept'));
    server.offline = true;
    await container.read(syncEngineProvider.notifier).sync();
    final status = container.read(syncEngineProvider);
    expect(status.phase, SyncPhase.failed);
    expect(status.message, contains("Can't reach the server"));
    expect(await db.select(db.sites).get(), hasLength(1));
  });
}
