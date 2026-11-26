import 'dart:typed_data';

import 'package:server/server.dart';

/// Settings for tests: the separate `fieldaudit_test` database (created by
/// docker-compose) and the cheapest bcrypt cost, so tests stay fast.
final testConfig = Config.fromEnvironment({'DB_NAME': 'fieldaudit_test', 'BCRYPT_ROUNDS': '4'});

/// A clean database: everything dropped, then all migrations applied.
Future<Db> openFreshTestDb() async {
  final db = Db.open(testConfig);
  await db.runScript('DROP SCHEMA public CASCADE; CREATE SCHEMA public;');
  await migrate(db);
  return db;
}

/// Empties all data tables between tests (keeps the schema).
Future<void> clearData(Db db) => db.runScript(
  'TRUNCATE users, organizations, refresh_tokens, forms, audits, corrective_actions RESTART IDENTITY CASCADE',
);

/// A user + org + owner access, ready for org-scoped service tests.
Future<OrgAccess> newOrgOwner(Db db, String email, {String orgName = 'Acme'}) async {
  final session = await AuthService(
    db,
    testConfig,
  ).register(email: email, password: 'secret123', name: email);
  final userId = (session['user']! as Map)['id'] as String;
  final org = await OrgService(db).create(userId, orgName);
  return OrgAccess(userId: userId, orgId: org['id'] as String, role: Role.owner);
}

/// Keeps "uploaded files" in memory during tests.
class MemoryFileStore implements FileStore {
  final files = <String, Uint8List>{};

  @override
  Future<void> write(String key, Uint8List bytes) async => files[key] = bytes;

  @override
  Future<Uint8List?> read(String key) async => files[key];

  @override
  Future<void> delete(String key) async => files.remove(key);
}
