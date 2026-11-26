import 'package:audit_core/audit_core.dart';
import 'package:server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late FormService forms;
  late SyncService sync;
  late OrgAccess owner;

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() async {
    await clearData(db);
    forms = FormService(db);
    sync = SyncService(db);
    owner = await newOrgOwner(db, 'asha@x.co');
  });

  Matcher apiError(int status) => isA<ApiError>().having((e) => e.status, 'status', status);

  test('draft → publish → edit draft → publish again: versions are frozen', () async {
    final form = await forms.create(owner, fireSafetyFormJson);
    expect(form['currentVersion'], 0);
    expect(form['hasDraftChanges'], isTrue);

    final v1 = await forms.publish(owner, form['id'] as String);
    expect((v1['currentVersion'], v1['hasDraftChanges']), (1, false));

    final edited = {...fireSafetyFormJson, 'title': 'Fire safety walk (v2)'};
    final draft = await forms.saveDraft(owner, form['id'] as String, edited);
    expect(draft['hasDraftChanges'], isTrue);
    expect(draft['title'], 'Fire safety walk (v2)');

    await forms.publish(owner, form['id'] as String);
    final versions = await db.query(
      'SELECT version, definition FROM form_versions WHERE form_id = @id ORDER BY version',
      {'id': form['id']},
    );
    expect(versions.map((v) => (v['definition'] as Map)['title']), [
      'Fire safety walk',
      'Fire safety walk (v2)',
    ]);
  });

  test('publishing a broken checklist is refused with the reasons', () async {
    final form = await forms.create(owner, {'title': 'Empty'});
    await expectLater(
      forms.publish(owner, form['id'] as String),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 422)
            .having((e) => (e.details! as List).length, 'issues', 2),
      ),
    );
  });

  test('stored definitions are cleaned through audit_core', () async {
    final form = await forms.create(owner, {
      'title': 'T',
      'sections': [
        {
          'id': 's',
          'title': 'S',
          'fields': [
            'junk',
            {'id': 'q', 'type': 'short_text', 'label': 'Q', 'hack': 1},
          ],
        },
      ],
    });
    final full = await forms.get(owner, form['id'] as String);
    final section = ((full['definition'] as Map)['sections'] as List).single as Map;
    final fields = section['fields'] as List;
    expect(fields, [
      {'id': 'q', 'type': 'short_text', 'label': 'Q'},
    ]);
  });

  test('inspectors only see published forms; other orgs see nothing', () async {
    await forms.create(owner, {'title': 'Draft only'});
    await forms.installSamples(owner);
    final inspector = OrgAccess(userId: owner.userId, orgId: owner.orgId, role: Role.inspector);
    expect((await forms.list(inspector)).map((f) => f['title']), [
      'Fire safety walk',
      'Kitchen hygiene',
    ]);
    expect(await forms.list(owner), hasLength(3));

    final stranger = await newOrgOwner(db, 'bob@x.co', orgName: 'Other');
    expect(await forms.list(stranger), isEmpty);
    final id = (await forms.list(owner)).first['id'] as String;
    await expectLater(forms.get(stranger, id), throwsA(apiError(404)));
  });

  test('sync: everything first time, then only changes (with tombstones)', () async {
    await SiteService(db).create(owner, name: 'Kitchen');
    await forms.installSamples(owner);
    final first = await sync.pull(owner, null);
    expect(first['sites']! as List, hasLength(1));
    final syncedForms = first['forms']! as List;
    expect(
      syncedForms.map((f) => (f as Map)['title']),
      containsAll(['Fire safety walk', 'Kitchen hygiene']),
    );
    expect(((syncedForms.first as Map)['definition'] as Map)['sections'], isNotEmpty);

    // Nothing changed since (older than the overlap window) → nothing sent.
    await db.query("UPDATE forms SET updated_at = now() - interval '1 minute'");
    await db.query("UPDATE sites SET updated_at = now() - interval '1 minute'");
    final quiet = await sync.pull(owner, first['serverTime']! as DateTime);
    expect(quiet['sites'], isEmpty);
    expect(quiet['forms'], isEmpty);

    // Archive a form → it comes back as a tombstone.
    final fireId =
        ((syncedForms.firstWhere((f) => (f as Map)['title'] == 'Fire safety walk'))
                as Map)['formId']
            as String;
    await forms.archive(owner, fireId);
    final after = await sync.pull(owner, first['serverTime']! as DateTime);
    expect((after['forms']! as List).single, containsPair('archived', true));
  });
}
