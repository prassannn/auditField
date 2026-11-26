/// Answers that fail the whole audit. Port of auditForm `lib/audits/auto-fail.ts`.
library;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'conditions.dart';
import 'models.dart';
import 'visibility.dart';

@immutable
class AutoFailure {
  const AutoFailure({
    required this.fieldId,
    required this.sectionId,
    required this.label,
    required this.answerLabel,
  });

  final String fieldId;
  final String sectionId;

  /// The question, e.g. "Fire exits clear?".
  final String label;

  /// What was answered, e.g. "No" or "9 °C".
  final String answerLabel;
}

String formatTemperature(double value, TemperatureUnit unit) =>
    '${jsString(value)} °${unit == TemperatureUnit.f ? 'F' : 'C'}';

/// At most one entry per question, and only for visible questions.
List<AutoFailure> autoFailures(FormDefinition definition, Answers answers) {
  final visible = visibleFieldIds(definition, answers);
  final out = <AutoFailure>[];
  for (final (:field, :section) in definition.inputFields) {
    if (!visible.contains(field.id)) continue;
    final value = answers[field.id];
    if (value == null) continue;
    final label = field.label.isEmpty ? 'Untitled question' : field.label;

    if (field.type == FieldType.temperature) {
      if (!field.autoFail || isInRange(field, value) != false) continue;
      out.add(
        AutoFailure(
          fieldId: field.id,
          sectionId: section.id,
          label: label,
          answerLabel: formatTemperature(toNumber(value) ?? 0, field.unit),
        ),
      );
      continue;
    }

    for (final option in field.options) {
      if (!option.autoFail || !looseEquals(value, option.label)) continue;
      out.add(
        AutoFailure(
          fieldId: field.id,
          sectionId: section.id,
          label: label,
          answerLabel: option.label,
        ),
      );
      break; // one finding per question
    }
  }
  return out;
}
