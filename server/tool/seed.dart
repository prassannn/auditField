// Fills an EMPTY database with demo data for a pilot.
//   cd server && dart run tool/seed.dart
// Uses the same DB_* environment variables as the server.
// ignore_for_file: avoid_print
import 'dart:io';

import 'package:server/server.dart';

Future<void> main() async {
  final config = Config.fromEnvironment();
  final db = Db.open(config);
  await migrate(db);
  final login = await seedDemo(db, config, password: Platform.environment['SEED_PASSWORD']);
  await db.close();
  if (login == null) {
    print('The database already has users: nothing was added.');
    return;
  }
  print('Demo data added. Sign in with:');
  print('  admin:     ${login['admin']}');
  print('  inspector: ${login['inspector']}');
  print('  password:  ${login['password']}');
}
