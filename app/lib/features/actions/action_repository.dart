import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../auth/data/session.dart';
import '../auth/session_controller.dart';

abstract final class ActionStatus {
  static const open = 'open';
  static const inProgress = 'in_progress';
  static const submitted = 'submitted';
  static const done = 'done';

  static String label(String status) => switch (status) {
    open => 'Open',
    inProgress => 'In progress',
    submitted => 'Waiting for check',
    done => 'Done',
    _ => status,
  };
}

const priorities = ['low', 'medium', 'high', 'critical'];

class ActionRepository {
  ActionRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Stream<List<ActionRow>> watchAll(String orgId) =>
      (_db.select(_db.correctiveActions)
            ..where((t) => t.orgId.equals(orgId))
            ..orderBy([(t) => OrderingTerm.asc(t.dueDate), (t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Stream<List<ActionRow>> watchForAudit(String auditId) =>
      (_db.select(_db.correctiveActions)..where((t) => t.auditId.equals(auditId))).watch();

  Stream<ActionRow?> watch(String id) =>
      (_db.select(_db.correctiveActions)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<String> create({
    required String orgId,
    required String auditId,
    required String? auditTitle,
    required String? siteName,
    required String? fieldId,
    required AppUser user,
    required ActionDetails details,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.correctiveActions)
        .insert(
          CorrectiveActionsCompanion.insert(
            id: id,
            orgId: orgId,
            auditId: auditId,
            fieldId: Value(fieldId),
            auditTitle: Value(auditTitle),
            siteName: Value(siteName),
            title: details.title,
            description: Value(details.description),
            priority: Value(details.priority),
            ownerId: Value(details.ownerId),
            ownerName: Value(details.ownerName),
            dueDate: Value(details.dueDate),
            createdBy: user.id,
            createdByName: user.name,
            updatedAt: DateTime.now(),
          ),
        );
    return id;
  }

  Future<void> updateDetails(String id, ActionDetails d) =>
      (_db.update(_db.correctiveActions)..where((t) => t.id.equals(id))).write(
        CorrectiveActionsCompanion(
          title: Value(d.title),
          description: Value(d.description),
          priority: Value(d.priority),
          ownerId: Value(d.ownerId),
          ownerName: Value(d.ownerName),
          dueDate: Value(d.dueDate),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
        ),
      );

  /// Something to upload (e.g. a new proof photo), without changing details.
  Future<void> markChanged(String id) =>
      (_db.update(_db.correctiveActions)..where((t) => t.id.equals(id))).write(
        CorrectiveActionsCompanion(updatedAt: Value(DateTime.now()), dirty: const Value(true)),
      );

  /// Changes the status ON THE PHONE right away ("optimistic"), and queues
  /// the change for the server, which has the final say when it syncs.
  Future<void> moveTo(String id, String status, {String? note}) =>
      (_db.update(_db.correctiveActions)..where((t) => t.id.equals(id))).write(
        CorrectiveActionsCompanion(
          status: Value(status),
          pendingTransition: Value(status),
          pendingNote: Value(note),
          proofNote: status == ActionStatus.submitted ? Value(note) : const Value.absent(),
          sendBackReason: status == ActionStatus.inProgress && note != null
              ? Value(note)
              : const Value.absent(),
          updatedAt: Value(DateTime.now()),
          dirty: const Value(true),
          syncError: const Value(null),
        ),
      );
}

/// What the action form edits.
class ActionDetails {
  const ActionDetails({
    required this.title,
    this.description,
    this.priority = 'medium',
    this.ownerId,
    this.ownerName,
    this.dueDate,
  });

  final String title;
  final String? description;
  final String priority;
  final String? ownerId;
  final String? ownerName;
  final String? dueDate;
}

final actionRepositoryProvider = Provider<ActionRepository>(
  (ref) => ActionRepository(ref.watch(appDatabaseProvider)),
);

final actionsProvider = StreamProvider.autoDispose<List<ActionRow>>((ref) {
  final orgId = ref.watch(currentOrgProvider)?.id ?? '';
  return ref.watch(actionRepositoryProvider).watchAll(orgId);
});

final auditActionsProvider = StreamProvider.autoDispose.family<List<ActionRow>, String>(
  (ref, auditId) => ref.watch(actionRepositoryProvider).watchForAudit(auditId),
);

final actionProvider = StreamProvider.autoDispose.family<ActionRow?, String>(
  (ref, id) => ref.watch(actionRepositoryProvider).watch(id),
);

/// What the CURRENT user may do with an action (mirrors the server rules,
/// so the right buttons show even offline).
class ActionPermissions {
  ActionPermissions(ActionRow a, String userId, OrgRole role)
    : isOwner = a.ownerId == userId,
      canVerify = role.isAdmin || (a.createdBy == userId && a.ownerId != userId),
      isAdmin = role.isAdmin,
      canEdit = role.isAdmin || a.createdBy == userId;

  final bool isOwner;
  final bool canVerify;
  final bool isAdmin;
  final bool canEdit;

  bool get canWork => isOwner || isAdmin;
}
