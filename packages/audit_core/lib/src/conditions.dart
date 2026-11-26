/// Show-if logic for ONE rule and ONE answer.
/// (Resolving the whole form, with cascades, lives in visibility.dart.)
/// Port of auditForm `lib/audits/conditions.ts` + `temperature.ts`.
library;

import 'answers.dart';
import 'models.dart';

/// Whether an answer passed, failed, or neither (N/A, unscored, unanswered).
enum Outcome { pass, fail }

/// Is a temperature reading inside the field's range? Null when the field
/// has no range or the reading isn't a number.
bool? isInRange(AuditField field, Object? value) {
  if (field.min == null && field.max == null) return null;
  final reading = toNumber(value);
  if (reading == null) return null;
  if (field.min != null && reading < field.min!) return false;
  if (field.max != null && reading > field.max!) return false;
  return true;
}

/// The option a single-choice answer selected (matched on its label).
FieldOption? selectedOption(AuditField field, Object? value) {
  if (value == null) return null;
  for (final o in field.options) {
    if (looseEquals(value, o.label)) return o;
  }
  return null;
}

/// - temperature: outside its range fails, inside passes, no range = neither
/// - choice: a `bad` tone or auto-fail option fails; a `good` tone or a
///   positive score passes; an option with neither (N/A) is neither
/// - multi-select: any failing selection fails the whole answer
Outcome? answerOutcome(AuditField field, Object? value) {
  if (!isAnswered(value)) return null;
  if (field.type == FieldType.temperature) {
    return switch (isInRange(field, value)) {
      null => null,
      true => Outcome.pass,
      false => Outcome.fail,
    };
  }
  if (field.options.isEmpty) return null;
  if (value is List) {
    var passed = false;
    for (final v in value) {
      final verdict = _optionVerdict(selectedOption(field, v));
      if (verdict == Outcome.fail) return Outcome.fail;
      if (verdict == Outcome.pass) passed = true;
    }
    return passed ? Outcome.pass : null;
  }
  return _optionVerdict(selectedOption(field, value));
}

Outcome? _optionVerdict(FieldOption? option) {
  if (option == null) return null;
  if (option.tone == OptionTone.bad || option.autoFail) return Outcome.fail;
  if (option.tone == OptionTone.good) return Outcome.pass;
  if (option.score != null) {
    return option.score! > 0 ? Outcome.pass : Outcome.fail;
  }
  return null;
}

bool _contains(Object? value, String needle) {
  final want = needle.trim().toLowerCase();
  if (want.isEmpty) return false;
  bool has(Object? v) => jsString(v).toLowerCase().contains(want);
  return switch (value) {
    List<Object?> l => l.any(has),
    Map<Object?, Object?> m => m.values.any(has),
    _ => has(value ?? ''),
  };
}

/// Does one rule hold for the controller's current answer?
///
/// - "Negative" operators (is not / does not contain) need an answer first:
///   a follow-up for "answer is not Yes" must not show before anyone answered.
/// - A rule that needs a value but has none is false: a half-written rule in
///   the builder must not reveal a question by accident.
bool evaluateRule(ConditionRule rule, AuditField controller, Object? value) {
  final answered = isAnswered(value);
  final target = rule.value ?? '';
  switch (rule.operator) {
    case ConditionOperator.isAnswered:
      return answered;
    case ConditionOperator.isNotAnswered:
      return !answered;
    case ConditionOperator.isFailed:
      return answerOutcome(controller, value) == Outcome.fail;
    case ConditionOperator.isPassed:
      return answerOutcome(controller, value) == Outcome.pass;
    case ConditionOperator.equals:
      return looseEquals(value, target);
    case ConditionOperator.notEquals:
      return answered && target.trim().isNotEmpty && !looseEquals(value, target);
    case ConditionOperator.contains:
      return answered && _contains(value, target);
    case ConditionOperator.notContains:
      return answered && target.trim().isNotEmpty && !_contains(value, target);
    case ConditionOperator.gt:
    case ConditionOperator.gte:
    case ConditionOperator.lt:
    case ConditionOperator.lte:
      final n = toNumber(value);
      final t = toNumber(target);
      if (n == null || t == null) return false;
      return switch (rule.operator) {
        ConditionOperator.gt => n > t,
        ConditionOperator.gte => n >= t,
        ConditionOperator.lt => n < t,
        _ => n <= t,
      };
  }
}

/// One-line summary, e.g. `"Chiller" fails OR "Freezer" is at most -18`.
String? describeCondition(ConditionGroup? group, String Function(String fieldId) labelOf) {
  if (group == null) return null;
  return group.rules
      .map((r) {
        final head = '"${labelOf(r.fieldId)}" ${r.operator.label}';
        return r.operator.needsValue ? '$head ${r.value ?? ''}'.trim() : head;
      })
      .join(group.matchAll ? ' AND ' : ' OR ');
}
