/// Checks run before an audit can be submitted.
/// Port of auditForm `lib/audits/validate-answers.ts`.
library;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'conditions.dart';
import 'json.dart';
import 'models.dart';
import 'visibility.dart';

/// What the inspector attached to one question.
@immutable
class FieldEvidence {
  const FieldEvidence({this.comment, this.photoAttachmentIds = const [], this.action});

  factory FieldEvidence.fromJson(Map<String, Object?> json) => FieldEvidence(
    comment: readString(json['comment']),
    photoAttachmentIds: readStrings(json['photoAttachmentIds']),
    action: readString(json['action']),
  );

  final String? comment;
  final List<String> photoAttachmentIds;

  /// Short corrective-action text typed on the question.
  final String? action;

  Map<String, Object?> toJson() => {
    if (comment != null) 'comment': comment,
    if (photoAttachmentIds.isNotEmpty) 'photoAttachmentIds': photoAttachmentIds,
    if (action != null) 'action': action,
  };
}

/// Evidence for the whole audit, keyed by field id.
typedef EvidenceMap = Map<String, FieldEvidence>;

@immutable
class FieldError {
  const FieldError(this.fieldId, this.message);

  final String fieldId;
  final String message;

  @override
  String toString() => '$fieldId: $message';
}

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

const _singleChoice = {
  FieldType.dropdown,
  FieldType.radio,
  FieldType.yesNo,
  FieldType.passFailNa,
  FieldType.compliance,
  FieldType.severity,
  FieldType.weightedScore,
};
const _numeric = {FieldType.number, FieldType.rating, FieldType.scale, FieldType.slider};

({double? min, double? max}) _boundsOf(AuditField f) => switch (f.type) {
  FieldType.rating => (min: 1, max: f.max ?? 5),
  FieldType.scale => (min: f.min ?? 0, max: f.max ?? 10),
  FieldType.slider => (min: f.min ?? 0, max: f.max ?? 100),
  _ => (min: f.min, max: f.max),
};

/// Problem with an ANSWERED value, or null if it's fine.
String? _checkValue(AuditField field, Object? value) {
  final labels = [for (final o in field.options) o.label];

  if (_numeric.contains(field.type)) {
    final n = toNumber(value);
    if (n == null) return 'Enter a number.';
    final (:min, :max) = _boundsOf(field);
    if (min != null && n < min) return 'Must be ${jsString(min)} or more.';
    if (max != null && n > max) return 'Must be ${jsString(max)} or less.';
    return null;
  }
  if (_singleChoice.contains(field.type) && labels.isNotEmpty) {
    return labels.any((l) => looseEquals(value, l)) ? null : 'Select one of the listed options.';
  }
  if (field.type.isMultiChoice && labels.isNotEmpty) {
    final selected = value is List ? value : [value];
    final unknown = selected.where((v) => !labels.any((l) => looseEquals(v, l)));
    return unknown.isEmpty ? null : 'Select only the listed options.';
  }
  switch (field.type) {
    case FieldType.email:
      return _email.hasMatch('$value') ? null : 'Enter a valid email address.';
    case FieldType.url:
      final uri = Uri.tryParse('$value');
      return uri != null && uri.hasScheme && uri.host.isNotEmpty
          ? null
          : 'Enter a valid URL (including https://).';
    default:
      return null;
  }
}

/// What a FAILED answer still needs (from its requireOnFail settings),
/// e.g. `['a photo', 'a corrective action']`.
///
/// [realPhotoIds]: photo ids that really exist for each question. When given,
/// ids not in it are ignored, so a made-up id can't satisfy "photo required".
/// [actionFieldIds]: questions that already have a corrective action record.
List<String> missingFailEvidence(
  AuditField field,
  Object? value, {
  EvidenceMap evidence = const {},
  Map<String, Set<String>>? realPhotoIds,
  Set<String> actionFieldIds = const {},
}) {
  final req = field.requireOnFail;
  if (req == null || answerOutcome(field, value) != Outcome.fail) {
    return const [];
  }
  final ev = evidence[field.id];
  final missing = <String>[];
  if (req.photo && (field.allowPhoto || field.type == FieldType.photo)) {
    final real = realPhotoIds?[field.id];
    final ids = (ev?.photoAttachmentIds ?? const <String>[]).where(
      (id) => realPhotoIds == null || (real?.contains(id) ?? false),
    );
    if (ids.isEmpty) missing.add('a photo');
  }
  if (req.comment && field.allowComment && (ev?.comment?.trim() ?? '').isEmpty) {
    missing.add('a comment');
  }
  if (req.action &&
      field.allowAction &&
      (ev?.action?.trim() ?? '').isEmpty &&
      !actionFieldIds.contains(field.id)) {
    missing.add('a corrective action');
  }
  return missing;
}

/// "This answer failed — add a photo and a corrective action before submitting."
String failEvidenceMessage(List<String> missing) {
  final list = missing.length > 1
      ? '${missing.sublist(0, missing.length - 1).join(', ')} and ${missing.last}'
      : missing.first;
  return 'This answer failed — add $list before submitting.';
}

/// Every problem blocking submit, for VISIBLE questions only
/// (a hidden question is never required).
List<FieldError> validateAnswers(
  FormDefinition definition,
  Answers answers, {
  EvidenceMap evidence = const {},
  Map<String, Set<String>>? realPhotoIds,
  Set<String> actionFieldIds = const {},
}) {
  final visible = visibleFieldIds(definition, answers);
  final errors = <FieldError>[];
  for (final (:field, section: _) in definition.inputFields) {
    if (!visible.contains(field.id)) continue;
    final value = answers[field.id];
    if (!isAnswered(value)) {
      if (field.required) {
        errors.add(FieldError(field.id, 'This question is required.'));
      }
      continue;
    }
    final message = _checkValue(field, value);
    if (message != null) {
      errors.add(FieldError(field.id, message));
      continue;
    }
    final missing = missingFailEvidence(
      field,
      value,
      evidence: evidence,
      realPhotoIds: realPhotoIds,
      actionFieldIds: actionFieldIds,
    );
    if (missing.isNotEmpty) {
      errors.add(FieldError(field.id, failEvidenceMessage(missing)));
    }
  }
  return errors;
}
