import 'package:server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late OrgService orgs;
  late SiteService sites;

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() async {
    await clearData(db);
    orgs = OrgService(db);
    sites = SiteService(db);
  });

  Future<String> user(String email) async {
    final s = await AuthService(
      db,
      testConfig,
    ).register(email: email, password: 'secret123', name: email);
    return (s['user']! as Map)['id'] as String;
  }

  Matcher apiError(int status) => isA<ApiError>().having((e) => e.status, 'status', status);

  test('creating an org makes you its owner', () async {
    final asha = await user('asha@x.co');
    final org = await orgs.create(asha, 'Acme Foods');
    expect(org['role'], 'owner');
    expect(await orgs.listForUser(asha), [
      {'id': org['id'], 'name': 'Acme Foods', 'role': 'owner'},
    ]);
  });

  group('members', () {
    late OrgAccess owner;

    setUp(() async {
      final asha = await user('asha@x.co');
      final org = await orgs.create(asha, 'Acme');
      owner = OrgAccess(userId: asha, orgId: org['id'] as String, role: Role.owner);
    });

    test('add an existing account; duplicates and unknown emails are refused', () async {
      await user('ravi@x.co');
      final added = await orgs.addMember(owner, 'RAVI@x.co', Role.inspector);
      expect(added['role'], 'inspector');
      expect((await orgs.members(owner.orgId)).map((m) => m['email']), ['asha@x.co', 'ravi@x.co']);
      await expectLater(orgs.addMember(owner, 'ravi@x.co', Role.admin), throwsA(apiError(409)));
      await expectLater(
        orgs.addMember(owner, 'ghost@x.co', Role.inspector),
        throwsA(apiError(404)),
      );
      await expectLater(orgs.addMember(owner, 'ravi@x.co', Role.owner), throwsA(apiError(400)));
    });

    test('the owner cannot be removed; others can', () async {
      final ravi = await user('ravi@x.co');
      await orgs.addMember(owner, 'ravi@x.co', Role.inspector);
      await expectLater(orgs.removeMember(owner, owner.userId), throwsA(apiError(403)));
      await orgs.removeMember(owner, ravi);
      expect(await orgs.members(owner.orgId), hasLength(1));
    });
  });

  test('sites: CRUD, soft delete, and NO access across organizations', () async {
    final asha = await user('asha@x.co');
    final bob = await user('bob@x.co');
    final acme = await orgs.create(asha, 'Acme');
    final other = await orgs.create(bob, 'Other Co');
    final a = OrgAccess(userId: asha, orgId: acme['id'] as String, role: Role.owner);
    final b = OrgAccess(userId: bob, orgId: other['id'] as String, role: Role.owner);

    final site = await sites.create(a, name: 'Kitchen 1', address: 'MG Road');
    final id = site['id'] as String;
    expect((await sites.update(a, id, name: 'Main kitchen'))['name'], 'Main kitchen');
    expect((await sites.update(a, id))['address'], 'MG Road', reason: 'absent fields unchanged');

    expect(await sites.list(b), isEmpty);
    await expectLater(sites.get(b, id), throwsA(apiError(404)));
    await expectLater(sites.update(b, id, name: 'hacked'), throwsA(apiError(404)));
    await expectLater(sites.delete(b, id), throwsA(apiError(404)));

    await sites.delete(a, id);
    expect(await sites.list(a), isEmpty);
    final row = await db.queryOne('SELECT deleted_at FROM sites WHERE id = @id', {'id': id});
    expect(row!['deleted_at'], isNotNull, reason: 'kept as a tombstone for syncing phones');
  });
}
