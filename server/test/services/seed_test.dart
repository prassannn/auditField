import 'package:server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() => clearData(db));

  test('seeds an empty database once, and the demo users can sign in', () async {
    final login = await seedDemo(db, testConfig, password: 'pilot-pass-1');
    expect(login!['admin'], 'admin@demo.test');
    expect(await seedDemo(db, testConfig), isNull, reason: 'never twice');

    final session = await AuthService(
      db,
      testConfig,
    ).login(email: 'inspector@demo.test', password: 'pilot-pass-1');
    final orgs = await OrgService(db).listForUser((session['user']! as Map)['id'] as String);
    expect(orgs.single['role'], 'inspector');
    final pulled = await SyncService(db).pull(
      OrgAccess(
        userId: (session['user']! as Map)['id'] as String,
        orgId: orgs.single['id'] as String,
        role: Role.inspector,
      ),
      null,
    );
    expect(pulled['sites']! as List, hasLength(3));
    expect(pulled['forms']! as List, hasLength(2));
  });
}
