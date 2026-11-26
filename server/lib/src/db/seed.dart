import 'dart:math';

import '../auth/auth_service.dart';
import '../auth/request_auth.dart';
import '../config.dart';
import '../forms/form_service.dart';
import '../orgs/org_service.dart';
import '../sites/site_service.dart';
import 'database.dart';

/// Demo data for a pilot: an organization with an admin and an inspector,
/// three sites and the two example checklists. Runs only on an EMPTY
/// database. Returns the sign-in details (or null if it didn't run).
Future<Map<String, String>?> seedDemo(Db db, Config config, {String? password}) async {
  final users = await db.queryOne('SELECT count(*) AS n FROM users');
  if ((users!['n'] as int) > 0) return null;

  final pw = password ?? _randomPassword();
  final auth = AuthService(db, config);
  final admin = await auth.register(email: 'admin@demo.test', password: pw, name: 'Demo Admin');
  await auth.register(email: 'inspector@demo.test', password: pw, name: 'Demo Inspector');
  final adminId = (admin['user']! as Map)['id'] as String;

  final orgs = OrgService(db);
  final org = await orgs.create(adminId, 'Demo Foods');
  final access = OrgAccess(userId: adminId, orgId: org['id'] as String, role: Role.owner);
  await orgs.addMember(access, 'inspector@demo.test', Role.inspector);

  final sites = SiteService(db);
  for (final (name, address) in [
    ('Central kitchen', 'Unit 4, MG Road'),
    ('Warehouse', 'Plot 18, Industrial Area'),
    ('Store 12', 'Brigade Road'),
  ]) {
    await sites.create(access, name: name, address: address);
  }
  await FormService(db).installSamples(access);
  return {'admin': 'admin@demo.test', 'inspector': 'inspector@demo.test', 'password': pw};
}

String _randomPassword() {
  const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return List.generate(12, (_) => chars[random.nextInt(chars.length)]).join();
}
