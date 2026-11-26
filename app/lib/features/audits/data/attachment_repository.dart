import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/database/app_database.dart';
import '../../auth/session_controller.dart';

/// An attachment WITHOUT its bytes (cheap to list).
@immutable
class AttachmentInfo {
  const AttachmentInfo({
    required this.id,
    required this.fieldId,
    required this.kind,
    this.actionId,
  });

  final String id;
  final String fieldId;
  final String kind;
  final String? actionId;
}

class AttachmentRepository {
  AttachmentRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  Future<String> add({
    required String orgId,
    required String auditId,
    required String fieldId,
    required String kind,
    required Uint8List bytes,
    String mime = 'image/jpeg',
    String? actionId,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            id: id,
            orgId: orgId,
            auditId: auditId,
            fieldId: fieldId,
            kind: kind,
            mime: mime,
            bytes: bytes,
            size: bytes.length,
            createdAt: DateTime.now(),
            actionId: Value(actionId),
          ),
        );
    return id;
  }

  Future<List<AttachmentInfo>> listForAction(String actionId) async {
    final t = _db.attachments;
    final query = _db.selectOnly(t)
      ..addColumns([t.id, t.fieldId, t.kind, t.actionId])
      ..where(t.actionId.equals(actionId))
      ..orderBy([OrderingTerm.asc(t.createdAt)]);
    return [
      for (final row in await query.get())
        AttachmentInfo(
          id: row.read(t.id)!,
          fieldId: row.read(t.fieldId)!,
          kind: row.read(t.kind)!,
          actionId: row.read(t.actionId),
        ),
    ];
  }

  Future<void> remove(String id) =>
      (_db.delete(_db.attachments)..where((t) => t.id.equals(id))).go();

  /// Only the small columns: listing never loads image bytes.
  Future<List<AttachmentInfo>> listFor(String auditId) async {
    final t = _db.attachments;
    final query = _db.selectOnly(t)
      ..addColumns([t.id, t.fieldId, t.kind, t.actionId])
      ..where(t.auditId.equals(auditId))
      ..orderBy([OrderingTerm.asc(t.createdAt)]);
    return [
      for (final row in await query.get())
        AttachmentInfo(
          id: row.read(t.id)!,
          fieldId: row.read(t.fieldId)!,
          kind: row.read(t.kind)!,
          actionId: row.read(t.actionId),
        ),
    ];
  }

  Future<void> storeDownloaded(String id, Uint8List bytes) => (_db.update(
    _db.attachments,
  )..where((t) => t.id.equals(id))).write(AttachmentsCompanion(bytes: Value(bytes)));

  Future<Uint8List?> bytes(String id) async {
    final t = _db.attachments;
    final query = _db.selectOnly(t)
      ..addColumns([t.bytes])
      ..where(t.id.equals(id));
    return (await query.getSingleOrNull())?.read(t.bytes);
  }
}

final attachmentRepositoryProvider = Provider<AttachmentRepository>(
  (ref) => AttachmentRepository(ref.watch(appDatabaseProvider)),
);

/// Image bytes for one attachment. Photos taken on this phone are already
/// here; photos from other devices arrive as details only, so the first
/// time one is shown it's downloaded and kept.
final attachmentBytesProvider = FutureProvider.autoDispose.family<Uint8List?, String>((
  ref,
  id,
) async {
  final repo = ref.watch(attachmentRepositoryProvider);
  final local = await repo.bytes(id);
  if (local == null || local.isNotEmpty) return local;
  try {
    final downloaded = await ref.read(apiClientProvider).getBytes('/v1/attachments/$id');
    await repo.storeDownloaded(id, downloaded);
    return downloaded;
  } on ApiException {
    return null; // offline: shown as an empty tile
  }
});
