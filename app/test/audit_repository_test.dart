import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/database/app_database.dart';
import 'package:fieldaudit/features/audits/data/audit_repository.dart';
import 'package:fieldaudit/features/auth/data/session.dart';
import 'package:fieldaudit/features/forms/form_providers.dart';

import 'dart:convert';

import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  late AuditRepository repo;
  const user = AppUser(id: 'u1', email: 'a@b.co', name: 'Asha');

  LocalForm kitchenForm() => LocalForm(
    FormRow(
      formId: 'f1',
      orgId: 'org1',
      versionId: 'v1',
      version: 1,
      title: 'Kitchen hygiene',
      definition: jsonEncode(kitchenHygieneFormJson),
      publishedAt: DateTime(2026, 11, 25),
    ),
  );

  setUp(() {
    db = testDatabase();
    repo = AuditRepository(db);
  });
  tearDown(() => db.close());

  test('start → autosave → submit refuses missing answers → submit scores it', () async {
    final id = await repo.start(orgId: 'org1', form: kitchenForm(), user: user);
    expect(id, hasLength(36), reason: 'a UUID made on the phone');

    final errors = await repo.submit(id);
    expect(errors.map((e) => e.fieldId), ['chiller', 'surfaces']);
    expect((await repo.get(id))!.isSubmitted, isFalse);

    await repo.saveWork(
      id,
      answers: {'chiller': 3, 'freezer': -20, 'surfaces': 'Compliant'},
      evidence: {},
    );
    expect(await repo.submit(id), isEmpty);

    final audit = (await repo.get(id))!;
    expect(audit.isSubmitted, isTrue);
    expect(
      (audit.row.scorePercent, audit.row.gradeLabel, audit.row.dirty),
      (100.0, 'Excellent', true),
    );
  });

  test('a submitted audit is final: autosave no longer changes it', () async {
    final id = await repo.start(orgId: 'org1', form: kitchenForm(), user: user);
    await repo.saveWork(id, answers: {'chiller': 3, 'surfaces': 'Compliant'}, evidence: {});
    await repo.submit(id);
    await repo.saveWork(id, answers: {'chiller': 99}, evidence: {});
    expect((await repo.get(id))!.answers['chiller'], 3);
  });

  test('the audit keeps its own copy of the checklist', () async {
    final id = await repo.start(orgId: 'org1', form: kitchenForm(), user: user);
    expect((await repo.get(id))!.definition.title, 'Kitchen hygiene');
  });

  test('discard works only for audits the server has never seen', () async {
    final local = await repo.start(orgId: 'org1', form: kitchenForm(), user: user);
    expect(await repo.discard(local), isTrue);

    final uploaded = await repo.start(orgId: 'org1', form: kitchenForm(), user: user);
    await (db.update(db.audits)..where((t) => t.id.equals(uploaded))).write(
      const AuditsCompanion(serverUpdatedAt: Value('2026-11-25T10:00:00Z')),
    );
    expect(await repo.discard(uploaded), isFalse);
  });
}
