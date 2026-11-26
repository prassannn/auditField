import 'dart:async';

import 'package:audit_core/audit_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart' show ActionRow;
import '../actions/action_repository.dart';
import 'data/attachment_repository.dart';
import 'data/audit_repository.dart';

@immutable
class ConductState {
  const ConductState({
    required this.audit,
    required this.answers,
    required this.evidence,
    this.attachments = const [],
    this.actionFieldIds = const {},
    this.errors = const {},
    this.submitAttempted = false,
  });

  /// Photos/signatures stored on the phone for this audit (no bytes).
  final List<AttachmentInfo> attachments;

  /// Questions that already have a corrective action. Part of the STATE so
  /// that adding an action redraws the screen (e.g. clears "still needs").
  final Set<String> actionFieldIds;

  final LocalAudit audit;
  final Answers answers;
  final EvidenceMap evidence;

  /// fieldId → message. Shown only after the first submit attempt, then
  /// kept up to date live as the inspector fixes things.
  final Map<String, String> errors;
  final bool submitAttempted;

  FormDefinition get definition => audit.definition;

  /// Photo ids that really exist, per question (stops a made-up id from
  /// satisfying "photo required").
  Map<String, Set<String>> get realPhotoIds {
    final out = <String, Set<String>>{};
    for (final a in attachments.where((a) => a.kind == 'photo')) {
      (out[a.fieldId] ??= {}).add(a.id);
    }
    return out;
  }

  bool get readOnly => audit.isSubmitted;

  ConductState copyWith({
    LocalAudit? audit,
    Answers? answers,
    EvidenceMap? evidence,
    List<AttachmentInfo>? attachments,
    Set<String>? actionFieldIds,
    Map<String, String>? errors,
    bool? submitAttempted,
  }) => ConductState(
    audit: audit ?? this.audit,
    answers: answers ?? this.answers,
    evidence: evidence ?? this.evidence,
    attachments: attachments ?? this.attachments,
    actionFieldIds: actionFieldIds ?? this.actionFieldIds,
    errors: errors ?? this.errors,
    submitAttempted: submitAttempted ?? this.submitAttempted,
  );
}

/// The audit being filled in. Answers update on screen INSTANTLY; saving to
/// the database waits until typing pauses for 400 ms ("debounce"), so we
/// don't write on every keystroke.
class ConductController extends AsyncNotifier<ConductState> {
  ConductController(this.auditId);

  final String auditId;
  Timer? _saveTimer;

  // Looked up ONCE in build(): Riverpod 3 forbids using `ref` while a
  // provider is being disposed, and that's exactly when we must save the
  // last few keystrokes.
  late AuditRepository _repo;
  late AttachmentRepository _files;
  ConductState? _unsaved;

  @override
  Future<ConductState> build() async {
    _repo = ref.read(auditRepositoryProvider);
    _files = ref.read(attachmentRepositoryProvider);
    // Questions with a corrective action satisfy "action required on fail".
    ref.listen(auditActionsProvider(auditId), (_, next) {
      final ids = {for (final a in next.value ?? const <ActionRow>[]) ?a.fieldId};
      final current = state.value;
      if (current == null) return;
      final updated = current.copyWith(actionFieldIds: ids);
      state = AsyncData(
        updated.submitAttempted ? updated.copyWith(errors: _errorsFor(updated)) : updated,
      );
    });
    // Follow the stored row, so sync results (uploaded, server score,
    // conflicts) show up while the screen is open. Answers being typed are
    // kept; a submitted audit takes everything from the database.
    final rows = _repo.watch(auditId).listen((fresh) {
      final current = state.value;
      if (fresh == null || current == null) return;
      state = AsyncData(
        fresh.isSubmitted
            ? current.copyWith(audit: fresh, answers: fresh.answers, evidence: fresh.evidence)
            : current.copyWith(audit: fresh),
      );
    });
    ref.onDispose(rows.cancel);
    ref.onDispose(() {
      _saveTimer?.cancel();
      final pending = _unsaved;
      if (pending != null && !pending.readOnly) {
        unawaited(_repo.saveWork(auditId, answers: pending.answers, evidence: pending.evidence));
      }
    });
    final audit = await _repo.get(auditId);
    if (audit == null) throw StateError('Audit not found.');
    return ConductState(
      audit: audit,
      answers: audit.answers,
      evidence: audit.evidence,
      attachments: await _files.listFor(auditId),
    );
  }

  /// Questions that already have a corrective action.
  Set<String> get actionFieldIds => state.value?.actionFieldIds ?? const {};

  // ---- Photos & signatures ----

  /// Adds a photo to a question. A PHOTO question stores the photo ids as
  /// its answer; any other question keeps them as evidence.
  Future<void> addPhoto(AuditField field, Uint8List bytes, String mime) async {
    final current = state.value;
    if (current == null || current.readOnly) return;
    final id = await _files.add(
      orgId: current.audit.row.orgId,
      auditId: auditId,
      fieldId: field.id,
      kind: 'photo',
      bytes: bytes,
      mime: mime,
    );
    final next = current.copyWith(
      attachments: [
        ...current.attachments,
        AttachmentInfo(id: id, fieldId: field.id, kind: 'photo'),
      ],
    );
    state = AsyncData(next);
    if (field.type == FieldType.photo) {
      setAnswer(field.id, [...photoIdsOf(field.id), id]);
    } else {
      final ev = next.evidence[field.id] ?? const FieldEvidence();
      setEvidence(
        field.id,
        FieldEvidence(
          comment: ev.comment,
          action: ev.action,
          photoAttachmentIds: [...ev.photoAttachmentIds, id],
        ),
      );
    }
  }

  Future<void> removePhoto(AuditField field, String attachmentId) async {
    final current = state.value;
    if (current == null || current.readOnly) return;
    await _files.remove(attachmentId);
    state = AsyncData(
      current.copyWith(attachments: [...current.attachments.where((a) => a.id != attachmentId)]),
    );
    if (field.type == FieldType.photo) {
      final rest = photoIdsOf(field.id).where((id) => id != attachmentId).toList();
      setAnswer(field.id, rest.isEmpty ? null : rest);
    } else {
      final ev = state.value!.evidence[field.id] ?? const FieldEvidence();
      setEvidence(
        field.id,
        FieldEvidence(
          comment: ev.comment,
          action: ev.action,
          photoAttachmentIds: [...ev.photoAttachmentIds.where((id) => id != attachmentId)],
        ),
      );
    }
  }

  /// Photo ids on a question, in the order they were taken.
  List<String> photoIdsOf(String fieldId) => [
    for (final a in state.value?.attachments ?? const <AttachmentInfo>[])
      if (a.fieldId == fieldId && a.kind == 'photo') a.id,
  ];

  /// Replaces the question's signature; the answer is the attachment id.
  Future<void> setSignature(AuditField field, Uint8List? pngBytes) async {
    final current = state.value;
    if (current == null || current.readOnly) return;
    final old = current.answers[field.id];
    if (old is String) await _files.remove(old);
    var attachments = [...current.attachments.where((a) => a.id != old)];
    String? id;
    if (pngBytes != null) {
      id = await _files.add(
        orgId: current.audit.row.orgId,
        auditId: auditId,
        fieldId: field.id,
        kind: 'signature',
        bytes: pngBytes,
        mime: 'image/png',
      );
      attachments = [...attachments, AttachmentInfo(id: id, fieldId: field.id, kind: 'signature')];
    }
    state = AsyncData(current.copyWith(attachments: attachments));
    setAnswer(field.id, id);
  }

  void setAnswer(String fieldId, Object? value) {
    final current = state.value;
    if (current == null || current.readOnly) return;
    final answers = {...current.answers};
    isAnswered(value) ? answers[fieldId] = value : answers.remove(fieldId);
    _update(current.copyWith(answers: answers));
  }

  void setEvidence(String fieldId, FieldEvidence evidence) {
    final current = state.value;
    if (current == null || current.readOnly) return;
    _update(current.copyWith(evidence: {...current.evidence, fieldId: evidence}));
  }

  void _update(ConductState next) {
    final shown = next.submitAttempted ? next.copyWith(errors: _errorsFor(next)) : next;
    state = AsyncData(shown);
    _unsaved = shown;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _saveNow);
  }

  Map<String, String> _errorsFor(ConductState s) => {
    for (final e in validateAnswers(
      s.definition,
      s.answers,
      evidence: s.evidence,
      realPhotoIds: s.realPhotoIds,
      actionFieldIds: s.actionFieldIds,
    ))
      e.fieldId: e.message,
  };

  Future<void> _saveNow() async {
    final pending = _unsaved;
    _unsaved = null;
    if (pending == null || pending.readOnly) return;
    await _repo.saveWork(auditId, answers: pending.answers, evidence: pending.evidence);
  }

  /// Returns the problems; empty means it was submitted.
  Future<Map<String, String>> submit() async {
    _saveTimer?.cancel();
    await _saveNow();
    final errors = await _repo.submit(
      auditId,
      realPhotoIds: state.value!.realPhotoIds,
      actionFieldIds: state.value!.actionFieldIds,
    );
    final current = state.value!;
    if (errors.isNotEmpty) {
      final map = {for (final e in errors) e.fieldId: e.message};
      state = AsyncData(current.copyWith(errors: map, submitAttempted: true));
      return map;
    }
    state = AsyncData(current.copyWith(audit: await _repo.get(auditId), errors: const {}));
    return const {};
  }
}

final conductControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ConductController, ConductState, String>(ConductController.new);
