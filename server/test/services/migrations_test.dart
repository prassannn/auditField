import 'package:server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

void main() {
  test('migrations run once; running again applies nothing', () async {
    final db = await openFreshTestDb();
    addTearDown(db.close);
    expect(await migrate(db), isEmpty);
    final names = await db.query('SELECT name FROM schema_migrations ORDER BY name');
    expect(names.map((r) => r['name']), [for (final (name, _) in migrations) name]);
  });
}
