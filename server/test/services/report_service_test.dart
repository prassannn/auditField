import 'package:server/server.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late OrgAccess owner;
  late OrgAccess inspector;
  late String versionId;
  const uuid = Uuid();

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() async {
    await clearData(db);
    owner = await newOrgOwner(db, 'boss@x.co');
    final s = await AuthService(
      db,
      testConfig,
    ).register(email: 'ravi@x.co', password: 'secret123', name: 'Ravi');
    await OrgService(db).addMember(owner, 'ravi@x.co', Role.inspector);
    inspector = OrgAccess(
      userId: (s['user']! as Map)['id'] as String,
      orgId: owner.orgId,
      role: Role.inspector,
    );
    final fire = (await FormService(db).installSamples(owner))
        .firstWhere((f) => f['title'] == 'Fire safety walk');
    versionId =
        (await db.queryOne('SELECT id FROM form_versions WHERE form_id = @f', {
              'f': fire['id'],
            }))!['id']
            as String;
  });

  Future<void> submitted(OrgAccess who, Map<String, Object?> answers) async {
    final audits = AuditService(db, MemoryFileStore());
    final id = uuid.v4();
    await audits.upsert(who, id, {
      'formVersionId': versionId,
      'answers': answers,
      'evidence': <String, Object?>{},
    });
    await audits.submit(who, id, {});
  }

  test('summary uses the server-scored audits; inspectors see only theirs', () async {
    const good = {
      'exits_clear': 'Yes',
      'emergency_lights': 'Pass',
      'extinguisher_count': 0,
      'signature': 's',
    };
    const meh = {
      'exits_clear': 'Yes',
      'emergency_lights': 'Fail',
      'extinguisher_count': 0,
      'signature': 's',
    };
    await submitted(inspector, good);
    await submitted(owner, meh);

    final all = await ReportService(db).summary(owner);
    expect((all['audits'], all['averageScore']), (2, 75.0));
    expect(
      (all['failingQuestions']! as List).single,
      containsPair('label', 'Emergency lighting working?'),
    );

    final mine = await ReportService(db).summary(inspector);
    expect((mine['audits'], mine['averageScore']), (1, 100.0));
  });
}
