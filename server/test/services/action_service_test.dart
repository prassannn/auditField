import 'dart:typed_data';

import 'package:server/server.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late ActionService actions;
  late AuditService audits;
  late OrgAccess owner; // org owner (admin powers)
  late OrgAccess inspector; // raises the action
  late OrgAccess fixer; // owns the action (an inspector too)
  late String auditId;
  late String versionId;
  const uuid = Uuid();

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());

  Future<OrgAccess> member(String email, String name) async {
    final s = await AuthService(
      db,
      testConfig,
    ).register(email: email, password: 'secret123', name: name);
    await OrgService(db).addMember(owner, email, Role.inspector);
    return OrgAccess(
      userId: (s['user']! as Map)['id'] as String,
      orgId: owner.orgId,
      role: Role.inspector,
    );
  }

  setUp(() async {
    await clearData(db);
    actions = ActionService(db);
    audits = AuditService(db, MemoryFileStore());
    owner = await newOrgOwner(db, 'boss@x.co');
    inspector = await member('ravi@x.co', 'Ravi');
    fixer = await member('meena@x.co', 'Meena');
    final fire = (await FormService(db).installSamples(owner))
        .firstWhere((f) => f['title'] == 'Fire safety walk');
    versionId =
        (await db.queryOne('SELECT id FROM form_versions WHERE form_id = @f', {
              'f': fire['id'],
            }))!['id']
            as String;
    auditId = uuid.v4();
    await audits.upsert(inspector, auditId, {
      'formVersionId': versionId,
      'answers': {'exits_clear': 'No'},
      'evidence': <String, Object?>{},
    });
  });

  TypeMatcher<ApiError> apiError(int status) =>
      isA<ApiError>().having((e) => e.status, 'status', status);

  Future<String> raise({String? ownerId}) async {
    final id = uuid.v4();
    await actions.upsert(inspector, id, {
      'auditId': auditId,
      'fieldId': 'exits_clear',
      'title': 'Clear the east stairs',
      'priority': 'high',
      'ownerId': ownerId ?? fixer.userId,
      'dueDate': '2026-11-30',
    });
    return id;
  }

  test('raise an action: names filled in, owner must be a member', () async {
    final id = await raise();
    final a = await actions.get(inspector, id);
    expect(
      (a['status'], a['ownerName'], a['createdByName'], a['dueDate'], a['auditTitle']),
      ('open', 'Meena', 'Ravi', '2026-11-30', 'Fire safety walk'),
    );

    final stranger = await newOrgOwner(db, 'zed@x.co', orgName: 'Other');
    await expectLater(
      actions.upsert(inspector, uuid.v4(), {
        'auditId': auditId,
        'title': 'X',
        'ownerId': stranger.userId,
      }),
      throwsA(apiError(400)),
    );
  });

  test('the full workflow, with the right person at each step', () async {
    final id = await raise();
    Future<String> move(OrgAccess who, String to, [String? note]) async =>
        (await actions.transition(who, id, {'to': to, 'note': ?note}))['status'] as String;

    await expectLater(
      move(inspector, 'in_progress'),
      throwsA(apiError(403)),
      reason: 'not the owner',
    );
    expect(await move(fixer, 'in_progress'), 'in_progress');
    await expectLater(move(fixer, 'submitted'), throwsA(apiError(422)), reason: 'proof needed');
    expect(await move(fixer, 'submitted', 'Boxes moved to store room'), 'submitted');

    await expectLater(move(fixer, 'done'), throwsA(apiError(403)), reason: 'own homework');
    await expectLater(
      move(inspector, 'in_progress'),
      throwsA(apiError(400)),
      reason: 'send back needs a reason',
    );
    expect(await move(inspector, 'in_progress', 'Still one box left'), 'in_progress');
    expect((await actions.get(fixer, id))['sendBackReason'], 'Still one box left');

    expect(await move(fixer, 'submitted', 'All clear now'), 'submitted');
    expect(await move(inspector, 'done'), 'done');
    expect(await move(inspector, 'done'), 'done', reason: 'repeat is harmless');
    await expectLater(move(fixer, 'open'), throwsA(apiError(409)));
  });

  test('the OWNER can add a proof photo (even without seeing the audit), and it counts', () async {
    final id = await raise();
    final proof = uuid.v4();
    await audits.putAttachment(
      fixer,
      auditId,
      proof,
      fieldId: 'exits_clear',
      kind: 'action_proof',
      actionId: id,
      mime: 'image/png',
      bytes: Uint8List.fromList([1]),
    );
    expect((await actions.transition(fixer, id, {'to': 'submitted'}))['status'], 'submitted');
    expect((await audits.readAttachment(fixer, proof)).$2, 'image/png');
    await expectLater(
      audits.get(fixer, auditId),
      throwsA(apiError(404)),
      reason: 'still no access to the audit',
    );

    final other = await member('lee@x.co', 'Lee');
    await expectLater(audits.readAttachment(other, proof), throwsA(apiError(404)));
  });

  test('an action record satisfies "requires a corrective action" at submit', () async {
    final photo = uuid.v4();
    await audits.putAttachment(
      inspector,
      auditId,
      photo,
      fieldId: 'exits_clear',
      kind: 'photo',
      mime: 'image/png',
      bytes: Uint8List.fromList([1]),
    );
    await audits.upsert(inspector, auditId, {
      'formVersionId': versionId,
      'answers': {
        'exits_clear': 'No',
        'blocked_exit': 'East',
        'emergency_lights': 'Pass',
        'extinguisher_count': 0,
        'signature': 's',
      },
      'evidence': {
        'exits_clear': {
          'photoAttachmentIds': [photo],
        },
      },
    });
    await expectLater(audits.submit(inspector, auditId, {}), throwsA(apiError(422)));
    await raise();
    expect((await audits.submit(inspector, auditId, {}))['status'], 'submitted');
  });

  test('visibility: raiser and owner see it; other inspectors do not; sync carries it', () async {
    final id = await raise();
    final other = await member('lee@x.co', 'Lee');
    expect((await actions.list(fixer)).single['id'], id);
    expect(await actions.list(other), isEmpty);
    await expectLater(actions.get(other, id), throwsA(apiError(404)));
    expect(await actions.list(owner), hasLength(1));
    expect(
      ((await SyncService(db).pull(fixer, null))['actions']! as List).single,
      containsPair('id', id),
    );
  });
}
