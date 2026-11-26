import 'dart:typed_data';

import 'package:server/server.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late AuditService audits;
  late MemoryFileStore files;
  late OrgAccess owner;
  late OrgAccess inspector;
  late String versionId;
  late String siteId;
  const uuid = Uuid();

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() async {
    await clearData(db);
    files = MemoryFileStore();
    audits = AuditService(db, files);
    owner = await newOrgOwner(db, 'owner@x.co');
    final ravi = await AuthService(
      db,
      testConfig,
    ).register(email: 'ravi@x.co', password: 'secret123', name: 'Ravi');
    await OrgService(db).addMember(owner, 'ravi@x.co', Role.inspector);
    inspector = OrgAccess(
      userId: (ravi['user']! as Map)['id'] as String,
      orgId: owner.orgId,
      role: Role.inspector,
    );
    final forms = await FormService(db).installSamples(owner);
    final fire = forms.firstWhere((f) => f['title'] == 'Fire safety walk');
    versionId =
        (await db.queryOne(
              'SELECT id FROM form_versions WHERE form_id = @f',
              {'f': fire['id']},
            ))!['id']
            as String;
    siteId = (await SiteService(db).create(owner, name: 'Floor 2'))['id'] as String;
  });

  TypeMatcher<ApiError> apiError(int status, [String? code]) => isA<ApiError>()
      .having((e) => e.status, 'status', status)
      .having((e) => e.code, 'code', code ?? anything);

  Map<String, Object?> body({Map<String, Object?> answers = const {}, Object? expected}) => {
    'formVersionId': versionId,
    'siteId': siteId,
    'answers': answers,
    'evidence': <String, Object?>{},
    'startedAt': '2026-11-25T08:00:00.000Z',
    'expectedUpdatedAt': ?expected,
  };

  const passing = {
    'exits_clear': 'Yes',
    'emergency_lights': 'Pass',
    'extinguisher_count': 3,
    'extinguishers_serviced': 'Pass',
    'signature': 'sig-1',
  };

  test("create with the phone's id; a retried create (lost reply) is not a conflict", () async {
    final id = uuid.v4();
    final created = await audits.upsert(inspector, id, body(answers: {'exits_clear': 'Yes'}));
    expect(
      (created['id'], created['status'], created['siteName'], created['createdByName']),
      (id, 'in_progress', 'Floor 2', 'Ravi'),
    );
    final again = await audits.upsert(inspector, id, body(answers: {'exits_clear': 'No'}));
    expect((again['answers'] as Map)['exits_clear'], 'No');
    expect(await db.query('SELECT id FROM audits'), hasLength(1));
  });

  test('optimistic concurrency: a stale expectedUpdatedAt is a conflict', () async {
    final id = uuid.v4();
    final v1 = await audits.upsert(inspector, id, body());
    final v1Time = (v1['updatedAt'] as DateTime).toIso8601String();
    final v2 = await audits.upsert(
      owner,
      id,
      body(answers: {'exits_clear': 'Yes'}, expected: v1Time),
    );
    expect((v2['answers'] as Map)['exits_clear'], 'Yes');

    // The inspector still holds v1's timestamp → conflict.
    await expectLater(
      audits.upsert(inspector, id, body(answers: {'exits_clear': 'No'}, expected: v1Time)),
      throwsA(apiError(409, 'conflict')),
    );
  });

  test('submit validates and scores ON THE SERVER, and is safe to repeat', () async {
    final id = uuid.v4();
    final created = await audits.upsert(inspector, id, body(answers: {'exits_clear': 'Yes'}));
    await expectLater(
      audits.submit(inspector, id, {}),
      throwsA(
        apiError(
          422,
          'validation_failed',
        ).having((ApiError e) => (e.details! as List).length, 'errors', 3),
      ),
    );
    final updated = await audits.upsert(
      inspector,
      id,
      body(answers: passing, expected: (created['updatedAt'] as DateTime).toIso8601String()),
    );
    final done = await audits.submit(inspector, id, {
      'expectedUpdatedAt': (updated['updatedAt'] as DateTime).toIso8601String(),
      'submittedAt': '2026-11-25T08:30:00.000Z',
    });
    expect(
      (done['status'], done['scorePercent'], done['gradeLabel'], done['autoFailed']),
      ('submitted', 100.0, 'Excellent', false),
    );
    expect(
      (done['submittedAt'] as DateTime).toUtc(),
      DateTime.utc(2026, 11, 25, 8, 30),
      reason: 'offline time kept',
    );

    expect(
      (await audits.submit(inspector, id, {}))['status'],
      'submitted',
      reason: 'repeat = same answer',
    );
    await expectLater(
      audits.upsert(inspector, id, body()),
      throwsA(apiError(409, 'already_submitted')),
    );
  });

  test('photo requirement on a failed answer needs a REAL uploaded photo', () async {
    final id = uuid.v4();
    final failing = {...passing, 'exits_clear': 'No', 'blocked_exit': 'East stairs'};
    await audits.upsert(inspector, id, {
      ...body(answers: failing),
      'evidence': {
        'exits_clear': {
          'photoAttachmentIds': ['p-forged'],
          'action': 'Clear it',
        },
      },
    });
    await expectLater(audits.submit(inspector, id, {}), throwsA(apiError(422)));

    final photoId = uuid.v4();
    await audits.putAttachment(
      inspector,
      id,
      photoId,
      fieldId: 'exits_clear',
      kind: 'photo',
      mime: 'image/jpeg',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    await audits.upsert(inspector, id, {
      ...body(answers: failing),
      'evidence': {
        'exits_clear': {
          'photoAttachmentIds': [photoId],
          'action': 'Clear it',
        },
      },
    });
    final done = await audits.submit(inspector, id, {});
    expect((done['gradeLabel'], done['autoFailed']), ('Fail', true));
  });

  test('attachments: limits, safe re-upload, and reading back', () async {
    final id = uuid.v4();
    await audits.upsert(inspector, id, body());
    final photoId = uuid.v4();
    final bytes = Uint8List.fromList(List.filled(100, 7));
    final first = await audits.putAttachment(
      inspector,
      id,
      photoId,
      fieldId: 'exits_clear',
      kind: 'photo',
      mime: 'image/png',
      bytes: bytes,
    );
    final again = await audits.putAttachment(
      inspector,
      id,
      photoId,
      fieldId: 'exits_clear',
      kind: 'photo',
      mime: 'image/png',
      bytes: bytes,
    );
    expect((first['alreadyUploaded'], again['alreadyUploaded']), (false, true));
    expect(files.files, hasLength(1));

    final (read, mime) = await audits.readAttachment(owner, photoId);
    expect((read.length, mime), (100, 'image/png'));

    await expectLater(
      audits.putAttachment(
        inspector,
        id,
        uuid.v4(),
        fieldId: 'f',
        kind: 'photo',
        mime: 'application/pdf',
        bytes: bytes,
      ),
      throwsA(apiError(400)),
    );
    await expectLater(
      audits.putAttachment(
        inspector,
        id,
        uuid.v4(),
        fieldId: 'f',
        kind: 'photo',
        mime: 'image/png',
        bytes: Uint8List(AuditService.maxUploadBytes + 1),
      ),
      throwsA(apiError(400)),
    );
  });

  test('who sees what: inspectors only their own; other orgs nothing', () async {
    final mine = uuid.v4();
    await audits.upsert(inspector, mine, body());
    final ownersOwn = uuid.v4();
    await audits.upsert(owner, ownersOwn, body());

    expect((await audits.list(inspector)).map((a) => a['id']), [mine]);
    expect(await audits.list(owner), hasLength(2));
    await expectLater(audits.get(inspector, ownersOwn), throwsA(apiError(404)));

    final stranger = await newOrgOwner(db, 'zed@x.co', orgName: 'Other');
    await expectLater(audits.get(stranger, mine), throwsA(apiError(404)));
    await expectLater(audits.upsert(stranger, mine, body()), throwsA(isA<ApiError>()));
  });

  test('sync sends audits and file details', () async {
    final id = uuid.v4();
    await audits.upsert(inspector, id, body());
    await audits.putAttachment(
      inspector,
      id,
      uuid.v4(),
      fieldId: 'exits_clear',
      kind: 'photo',
      mime: 'image/png',
      bytes: Uint8List.fromList([1]),
    );
    final pulled = await SyncService(db).pull(inspector, null);
    final audit = (pulled['audits']! as List).single as Map;
    expect((audit['id'], audit['formTitle']), (id, 'Fire safety walk'));
    expect((pulled['attachments']! as List).single, containsPair('fieldId', 'exits_clear'));
  });
}
