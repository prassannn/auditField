import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../auth/data/session.dart';
import '../../forms/form_providers.dart';

/// Audit statuses on the phone.
abstract final class AuditStatus {
  static const inProgress = 'in_progress';
  static const submitted = 'submitted';
}

Answers decodeAnswers(String json) => Map<String, Object?>.from(jsonDecode(json) as Map);

EvidenceMap decodeEvidence(String json) => {
  for (final MapEntry(:key, :value) in (jsonDecode(json) as Map).entries)
    '$key': FieldEvidence.fromJson(Map<String, Object?>.from(value as Map)),
};

String encodeEvidence(EvidenceMap evidence) =>
    jsonEncode({for (final e in evidence.entries) e.key: e.value.toJson()});

/// An audit row with its JSON parsed.
class LocalAudit {
  LocalAudit(this.row)
    : definition = FormDefinition.fromJson(jsonDecode(row.definition) as Map<String, Object?>),
      answers = decodeAnswers(row.answers),
      evidence = decodeEvidence(row.evidence);

  final AuditRow row;
  final FormDefinition definition;
  final Answers answers;
  final EvidenceMap evidence;

  String get id => row.id;
  bool get isSubmitted => row.status == AuditStatus.submitted;
  Progress get progress => answeredProgress(definition, answers);
}

/// All reading and writing of audits on the phone. Works with no network:
/// the sync engine uploads `dirty` audits later.
class AuditRepository {
  AuditRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<LocalAudit>> watchAll(String orgId) {
    final query = _db.select(_db.audits)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch().map((rows) => [for (final r in rows) LocalAudit(r)]);
  }

  Future<LocalAudit?> get(String id) async {
    final row = await (_db.select(_db.audits)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : LocalAudit(row);
  }

  Stream<LocalAudit?> watch(String id) => (_db.select(_db.audits)..where((t) => t.id.equals(id)))
      .watchSingleOrNull()
      .map((row) => row == null ? null : LocalAudit(row));

  Future<String> start({
    required String orgId,
    required LocalForm form,
    required AppUser user,
    SiteRow? site,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    await _db
        .into(_db.audits)
        .insert(
          AuditsCompanion.insert(
            id: id,
            orgId: orgId,
            formId: form.formId,
            formVersionId: form.versionId,
            formTitle: form.title,
            definition: form.row.definition,
            siteId: Value(site?.id),
            siteName: Value(site?.name),
            status: AuditStatus.inProgress,
            createdBy: user.id,
            createdByName: user.name,
            startedAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  /// Autosave. Ignored once submitted (a submitted audit is final).
  Future<void> saveWork(String id, {required Answers answers, required EvidenceMap evidence}) =>
      (_db.update(
        _db.audits,
      )..where((t) => t.id.equals(id) & t.status.equals(AuditStatus.inProgress))).write(
        AuditsCompanion(
          answers: Value(jsonEncode(answers)),
          evidence: Value(encodeEvidence(evidence)),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        ),
      );

  /// Validates with audit_core; when there's nothing to fix, scores the audit
  /// and marks it submitted. Returns the problems (empty = submitted).
  Future<List<FieldError>> submit(
    String id, {
    Map<String, Set<String>>? realPhotoIds,
    Set<String> actionFieldIds = const {},
  }) async {
    final audit = await get(id);
    if (audit == null || audit.isSubmitted) return const [];
    final errors = validateAnswers(
      audit.definition,
      audit.answers,
      evidence: audit.evidence,
      realPhotoIds: realPhotoIds,
      actionFieldIds: actionFieldIds,
    );
    if (errors.isNotEmpty) return errors;
    final result = evaluateAudit(audit.definition, audit.answers);
    final now = DateTime.now();
    await (_db.update(_db.audits)..where((t) => t.id.equals(id))).write(
      AuditsCompanion(
        status: const Value(AuditStatus.submitted),
        scorePercent: Value(result.scorePercent),
        gradeLabel: Value(result.grade?.label),
        gradeColor: Value(result.grade?.color),
        autoFailed: Value(result.autoFailed),
        submittedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
    return const [];
  }

  /// Throws away an audit the server has never seen.
  Future<bool> discard(String id) async {
    final deleted = await (_db.delete(
      _db.audits,
    )..where((t) => t.id.equals(id) & t.serverUpdatedAt.isNull())).go();
    return deleted > 0;
  }
}

final auditRepositoryProvider = Provider<AuditRepository>(
  (ref) => AuditRepository(ref.watch(appDatabaseProvider)),
);
