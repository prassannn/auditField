import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/database/app_database.dart';
import '../audits/data/audit_repository.dart';
import '../auth/session_controller.dart';

enum SyncPhase { idle, syncing, failed }

@immutable
class SyncStatus {
  const SyncStatus({this.phase = SyncPhase.idle, this.lastSyncedAt, this.message});

  final SyncPhase phase;
  final DateTime? lastSyncedAt;

  /// Why the last sync failed (shown to the user).
  final String? message;

  bool get isSyncing => phase == SyncPhase.syncing;
}

/// Keeps the phone's database and the server in step.
///
/// The phone is the "source of truth" for work done on it, so a sync is:
///   1. PUSH: every audit marked `dirty` (changed since its last upload):
///      answers → photos → submit, in that order (the server checks photos
///      when it validates the submit).
///   2. PULL: everything that changed on the server since last time.
///
/// It's "state-based": instead of a queue of operations to replay, the
/// `dirty` flag says WHAT needs sending, and we always send the latest state.
/// Interrupted halfway? The next sync simply sends it again; every server
/// call is safe to repeat (ids are made on the phone).
class SyncEngine extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => const SyncStatus();

  AppDatabase get _db => ref.read(appDatabaseProvider);
  ApiClient get _api => ref.read(apiClientProvider);

  Future<void> sync() async {
    final orgId = ref.read(currentOrgProvider)?.id;
    if (orgId == null || state.isSyncing) return;
    state = SyncStatus(phase: SyncPhase.syncing, lastSyncedAt: state.lastSyncedAt);
    try {
      await push(orgId);
      await pull(orgId);
      state = SyncStatus(lastSyncedAt: DateTime.now());
    } on ApiException catch (e) {
      state = SyncStatus(
        phase: SyncPhase.failed,
        lastSyncedAt: state.lastSyncedAt,
        message: e.message,
      );
    }
  }

  /// Audits on this phone the server hasn't received yet.
  Future<int> pendingCount() async {
    final orgId = ref.read(currentOrgProvider)?.id ?? '';
    final audits = await (_db.select(
      _db.audits,
    )..where((t) => t.orgId.equals(orgId) & t.dirty.equals(true))).get();
    final actions = await (_db.select(
      _db.correctiveActions,
    )..where((t) => t.orgId.equals(orgId) & t.dirty.equals(true))).get();
    return audits.length + actions.length;
  }

  // ---------------------------------------------------------------- PUSH

  Future<void> push(String orgId) async {
    final dirty =
        await (_db.select(_db.audits)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.dirty.equals(true) &
                  // SQL gotcha: `NULL != 'conflict'` is NULL (not true), so
                  // the "no error" case must be spelled out with IS NULL.
                  (t.syncError.isNull() | t.syncError.isNotValue('conflict')),
            ))
            .get();
    for (final audit in dirty) {
      try {
        await _pushAudit(audit);
      } on ApiException catch (e) {
        if (e.isNetwork) rethrow; // no signal: stop, try again later
        await _recordFailure(audit, e);
      }
    }
    // Actions AFTER audits: an action needs its audit on the server first.
    final actions = await (_db.select(
      _db.correctiveActions,
    )..where((t) => t.orgId.equals(orgId) & t.dirty.equals(true))).get();
    for (final action in actions) {
      try {
        await _pushAction(action);
      } on ApiException catch (e) {
        if (e.isNetwork) rethrow;
        await _recordActionFailure(action, e);
      }
    }
  }

  Future<void> _pushAction(ActionRow a) async {
    // Only someone allowed to EDIT the action sends its details (new
    // actions, whoever raised it, admins). The OWNER only sends proof
    // photos and status changes; sending details would be refused (403)
    // and block their work (a real bug found when testing on a phone).
    final me = ref.read(sessionProvider).value?.user.id;
    final isAdmin = ref.read(currentOrgProvider)?.role.isAdmin ?? false;
    final canEditDetails = a.serverUpdatedAt == null || a.createdBy == me || isAdmin;
    Map<String, dynamic>? serverRow;
    if (canEditDetails) {
      serverRow = await _api.put<Map<String, dynamic>>('/v1/actions/${a.id}', {
        'auditId': a.auditId,
        'fieldId': a.fieldId,
        'title': a.title,
        'description': a.description,
        'priority': a.priority,
        'ownerId': a.ownerId,
        'dueDate': a.dueDate,
        'expectedUpdatedAt': ?a.serverUpdatedAt,
      });
    }
    final proofs = await (_db.select(
      _db.attachments,
    )..where((t) => t.actionId.equals(a.id) & t.uploaded.equals(false))).get();
    for (final file in proofs) {
      await _api.putMultipart<Map<String, dynamic>>(
        '/v1/audits/${a.auditId}/attachments/${file.id}',
        fields: {'fieldId': file.fieldId, 'kind': file.kind, 'actionId': a.id},
        bytes: file.bytes,
        mime: file.mime,
      );
      await (_db.update(_db.attachments)..where((t) => t.id.equals(file.id))).write(
        const AttachmentsCompanion(uploaded: Value(true)),
      );
    }
    if (a.pendingTransition != null) {
      serverRow = await _api.post<Map<String, dynamic>>('/v1/actions/${a.id}/transition', {
        'to': a.pendingTransition,
        'note': ?a.pendingNote,
      });
    }
    serverRow ??= await _api.get<Map<String, dynamic>>('/v1/actions/${a.id}');
    final current = await (_db.select(
      _db.correctiveActions,
    )..where((t) => t.id.equals(a.id))).getSingleOrNull();
    final stillSame = current?.updatedAt == a.updatedAt;
    await _saveServerAction(serverRow, a.orgId, force: true);
    if (!stillSame && current != null) {
      // Changed again during the upload: keep the newer local edits queued.
      await _db
          .into(_db.correctiveActions)
          .insertOnConflictUpdate(
            current.copyWith(serverUpdatedAt: Value(serverRow['updatedAt'] as String), dirty: true),
          );
    }
  }

  Future<void> _recordActionFailure(ActionRow a, ApiException e) async {
    if (a.pendingTransition != null && e.code != 'conflict') {
      // The server refused the status change: show its real state again.
      try {
        final server = await _api.get<Map<String, dynamic>>('/v1/actions/${a.id}');
        await _saveServerAction(server, a.orgId, force: true);
      } on ApiException {
        // keep what we have
      }
    }
    await (_db.update(_db.correctiveActions)..where((t) => t.id.equals(a.id))).write(
      CorrectiveActionsCompanion(syncError: Value(e.code == 'conflict' ? 'conflict' : e.message)),
    );
  }

  Future<void> _saveServerAction(Map<String, dynamic> c, String orgId, {bool force = false}) async {
    final id = c['id'] as String;
    final local = await (_db.select(
      _db.correctiveActions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (local != null && local.dirty && !force) return;
    if (c['deletedAt'] != null) {
      await (_db.delete(_db.correctiveActions)..where((t) => t.id.equals(id))).go();
      return;
    }
    await _db
        .into(_db.correctiveActions)
        .insertOnConflictUpdate(
          CorrectiveActionsCompanion.insert(
            id: id,
            orgId: orgId,
            auditId: c['auditId'] as String,
            fieldId: Value(c['fieldId'] as String?),
            auditTitle: Value((c['auditTitle'] as String?) ?? local?.auditTitle),
            siteName: Value((c['siteName'] as String?) ?? local?.siteName),
            title: c['title'] as String,
            description: Value(c['description'] as String?),
            priority: Value(c['priority'] as String),
            status: Value(c['status'] as String),
            ownerId: Value(c['ownerId'] as String?),
            ownerName: Value(c['ownerName'] as String?),
            dueDate: Value(c['dueDate'] as String?),
            proofNote: Value(c['proofNote'] as String?),
            sendBackReason: Value(c['sendBackReason'] as String?),
            createdBy: (c['createdBy'] as String?) ?? '',
            createdByName: c['createdByName'] as String,
            updatedAt: DateTime.parse(c['updatedAt'] as String).toLocal(),
            pendingTransition: const Value(null),
            pendingNote: const Value(null),
            dirty: const Value(false),
            serverUpdatedAt: Value(c['updatedAt'] as String),
            syncError: const Value(null),
          ),
        );
  }

  Future<void> _pushAudit(AuditRow audit) async {
    // 1. Answers (creates the audit on the server the first time).
    final saved = await _api.put<Map<String, dynamic>>('/v1/audits/${audit.id}', {
      'formVersionId': audit.formVersionId,
      'siteId': audit.siteId,
      'answers': jsonDecode(audit.answers),
      'evidence': jsonDecode(audit.evidence),
      'startedAt': audit.startedAt.toUtc().toIso8601String(),
      'expectedUpdatedAt': ?audit.serverUpdatedAt,
    });

    var serverRow = saved;

    // 2. Photos and signatures not sent yet (oldest first).
    final files =
        await (_db.select(_db.attachments)
              ..where(
                (t) =>
                    t.auditId.equals(audit.id) &
                    t.uploaded.equals(false) &
                    t.kind.isNotValue('action_proof'), // these go with their action
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    for (final file in files) {
      await _api.putMultipart<Map<String, dynamic>>(
        '/v1/audits/${audit.id}/attachments/${file.id}',
        fields: {'fieldId': file.fieldId, 'kind': file.kind, 'actionId': ?file.actionId},
        bytes: file.bytes,
        mime: file.mime,
      );
      await (_db.update(_db.attachments)..where((t) => t.id.equals(file.id))).write(
        const AttachmentsCompanion(uploaded: Value(true)),
      );
    }

    // 3. Submit, if the inspector submitted it on the phone.
    if (audit.status == AuditStatus.submitted) {
      serverRow = await _api.post<Map<String, dynamic>>('/v1/audits/${audit.id}/submit', {
        'expectedUpdatedAt': saved['updatedAt'],
        'submittedAt': audit.submittedAt?.toUtc().toIso8601String(),
      });
    }

    // 4. Done, unless the inspector changed it again while we were sending.
    final stillSame =
        (await (_db.select(
          _db.audits,
        )..where((t) => t.id.equals(audit.id))).getSingleOrNull())?.updatedAt ==
        audit.updatedAt;
    await (_db.update(_db.audits)..where((t) => t.id.equals(audit.id))).write(
      AuditsCompanion(
        serverUpdatedAt: Value(serverRow['updatedAt'] as String),
        syncError: const Value(null),
        dirty: Value(!stillSame),
        // The server's own score is the official one.
        scorePercent: Value((serverRow['scorePercent'] as num?)?.toDouble()),
        gradeLabel: Value(serverRow['gradeLabel'] as String?),
        gradeColor: Value(serverRow['gradeColor'] as String?),
        autoFailed: Value(serverRow['autoFailed'] as bool? ?? false),
      ),
    );
  }

  Future<void> _recordFailure(AuditRow audit, ApiException e) async {
    if (e.code == 'already_submitted' && e.details is Map) {
      // Someone finished it elsewhere: their submitted copy wins.
      await _saveServerAudit(
        Map<String, dynamic>.from(e.details! as Map),
        audit.orgId,
        force: true,
      );
      return;
    }
    await (_db.update(_db.audits)..where((t) => t.id.equals(audit.id))).write(
      AuditsCompanion(syncError: Value(e.code == 'conflict' ? 'conflict' : e.message)),
    );
  }

  // ------------------------------------------------------- CONFLICTS

  /// "Keep mine": overwrite the server with this phone's answers.
  Future<void> keepMine(String auditId) async {
    final server = await _api.get<Map<String, dynamic>>('/v1/audits/$auditId');
    await (_db.update(_db.audits)..where((t) => t.id.equals(auditId))).write(
      AuditsCompanion(
        serverUpdatedAt: Value(server['updatedAt'] as String),
        syncError: const Value(null),
        dirty: const Value(true),
      ),
    );
    await sync();
  }

  /// "Use theirs": replace this phone's answers with the server's.
  Future<void> useTheirs(String auditId) async {
    final server = await _api.get<Map<String, dynamic>>('/v1/audits/$auditId');
    final orgId = ref.read(currentOrgProvider)?.id ?? '';
    await _saveServerAudit(server, orgId, force: true);
  }

  // ---------------------------------------------------------------- PULL

  Future<void> pull(String orgId) async {
    final sinceKey = 'sync.$orgId.since';
    final since = await _db.readKv(sinceKey);
    final data = await _api.get<Map<String, dynamic>>('/v1/sync', query: {'since': ?since});

    await _db.transaction(() async {
      for (final site in _list(data['sites'])) {
        if (site['deletedAt'] != null) {
          await (_db.delete(_db.sites)..where((t) => t.id.equals(site['id'] as String))).go();
        } else {
          await _db
              .into(_db.sites)
              .insertOnConflictUpdate(
                SitesCompanion.insert(
                  id: site['id'] as String,
                  orgId: orgId,
                  name: site['name'] as String,
                  address: Value(site['address'] as String?),
                ),
              );
        }
      }
      for (final form in _list(data['forms'])) {
        if (form['archived'] == true) {
          await (_db.delete(
            _db.forms,
          )..where((t) => t.formId.equals(form['formId'] as String))).go();
        } else {
          await _db
              .into(_db.forms)
              .insertOnConflictUpdate(
                FormsCompanion.insert(
                  formId: form['formId'] as String,
                  orgId: orgId,
                  versionId: form['versionId'] as String,
                  version: form['version'] as int,
                  title: form['title'] as String,
                  definition: jsonEncode(form['definition']),
                  publishedAt: DateTime.parse(form['publishedAt'] as String),
                ),
              );
        }
      }
      for (final audit in _list(data['audits'])) {
        await _saveServerAudit(audit, orgId);
      }
      for (final file in _list(data['attachments'])) {
        // Details only: the image downloads when someone looks at it.
        await _db
            .into(_db.attachments)
            .insert(
              AttachmentsCompanion.insert(
                id: file['id'] as String,
                orgId: orgId,
                auditId: file['auditId'] as String,
                fieldId: file['fieldId'] as String,
                kind: file['kind'] as String,
                mime: file['mime'] as String,
                bytes: Uint8List(0),
                size: file['size'] as int,
                createdAt: DateTime.now(),
                actionId: Value(file['actionId'] as String?),
                uploaded: const Value(true),
              ),
              mode: InsertMode.insertOrIgnore, // already here (e.g. taken on this phone)
            );
      }
      if (data['actions'] != null) await applyActions(_list(data['actions']), orgId);
      await _db.writeKv(sinceKey, data['serverTime'] as String);
    });
  }

  Future<void> applyActions(List<Map<String, dynamic>> actions, String orgId) async {
    for (final action in actions) {
      await _saveServerAction(action, orgId);
    }
  }

  /// Stores the server's copy of an audit, unless this phone has unsent
  /// changes to it (those win until they're uploaded) or [force].
  Future<void> _saveServerAudit(Map<String, dynamic> a, String orgId, {bool force = false}) async {
    final id = a['id'] as String;
    final local = await (_db.select(_db.audits)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (local != null && local.dirty && !force) return;
    if (a['deletedAt'] != null) {
      await (_db.delete(_db.audits)..where((t) => t.id.equals(id))).go();
      return;
    }
    DateTime? time(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();
    await _db
        .into(_db.audits)
        .insertOnConflictUpdate(
          AuditsCompanion.insert(
            id: id,
            orgId: orgId,
            formId: a['formId'] as String,
            formVersionId: a['formVersionId'] as String,
            formTitle: (a['formTitle'] as String?) ?? local?.formTitle ?? 'Audit',
            definition: jsonEncode(a['definition']),
            siteId: Value(a['siteId'] as String?),
            siteName: Value(a['siteName'] as String?),
            status: a['status'] as String,
            answers: Value(jsonEncode(a['answers'])),
            evidence: Value(jsonEncode(a['evidence'])),
            scorePercent: Value((a['scorePercent'] as num?)?.toDouble()),
            gradeLabel: Value(a['gradeLabel'] as String?),
            gradeColor: Value(a['gradeColor'] as String?),
            autoFailed: Value(a['autoFailed'] as bool? ?? false),
            createdBy: (a['createdBy'] as String?) ?? '',
            createdByName: a['createdByName'] as String,
            startedAt: time(a['startedAt'])!,
            updatedAt: time(a['updatedAt'])!,
            submittedAt: Value(time(a['submittedAt'])),
            dirty: const Value(false),
            serverUpdatedAt: Value(a['updatedAt'] as String),
            syncError: const Value(null),
          ),
        );
  }

  static List<Map<String, dynamic>> _list(Object? v) =>
      v is List ? v.cast<Map<String, dynamic>>() : const [];
}

final syncEngineProvider = NotifierProvider<SyncEngine, SyncStatus>(SyncEngine.new);

/// How many audits are waiting to be uploaded (live).
final pendingUploadsProvider = StreamProvider.autoDispose<int>((ref) {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.audits)..where((t) => t.orgId.equals(orgId) & t.dirty.equals(true));
  return query.watch().map((rows) => rows.length);
});
