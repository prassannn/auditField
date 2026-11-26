/// Problems in a checklist's design, found BEFORE anyone fills it in.
/// Errors block publishing; warnings are shown to the author.
library;

import 'package:meta/meta.dart';

import 'grade.dart';
import 'models.dart';

enum IssueSeverity { error, warning }

@immutable
class DefinitionIssue {
  const DefinitionIssue(this.severity, this.message, {this.fieldId, this.sectionId});

  final IssueSeverity severity;
  final String message;
  final String? fieldId;
  final String? sectionId;

  bool get isError => severity == IssueSeverity.error;

  Map<String, Object?> toJson() => {
    'severity': severity.name,
    'message': message,
    'fieldId': ?fieldId,
    'sectionId': ?sectionId,
  };

  @override
  String toString() => '${severity.name}: $message';
}

const _needsOptions = {
  FieldType.dropdown,
  FieldType.multiSelect,
  FieldType.radio,
  FieldType.checkboxGroup,
  FieldType.yesNo,
  FieldType.passFailNa,
  FieldType.compliance,
  FieldType.severity,
  FieldType.weightedScore,
};

List<DefinitionIssue> checkDefinition(FormDefinition definition) {
  final issues = <DefinitionIssue>[];
  void error(String m, {String? field, String? section}) =>
      issues.add(DefinitionIssue(IssueSeverity.error, m, fieldId: field, sectionId: section));
  void warn(String m, {String? field, String? section}) =>
      issues.add(DefinitionIssue(IssueSeverity.warning, m, fieldId: field, sectionId: section));

  if (definition.title.trim().isEmpty) error('Give the checklist a title.');
  if (definition.sections.isEmpty) error('Add at least one section.');
  if (definition.inputFields.isEmpty) error('Add at least one question.');

  // Every id must be unique: answers are stored by question id.
  final seen = <String>{};
  for (final section in definition.sections) {
    if (section.id.isEmpty || !seen.add(section.id)) {
      error('Section "${section.title}" needs a unique id.', section: section.id);
    }
    if (section.title.trim().isEmpty) warn('A section has no title.', section: section.id);
    for (final field in section.fields) {
      if (field.id.isEmpty || !seen.add(field.id)) {
        error('Question "${field.label}" needs a unique id.', field: field.id);
      }
      if (field.label.trim().isEmpty) error('A question has no text.', field: field.id);
      if (_needsOptions.contains(field.type) && field.options.isEmpty) {
        error('"${field.label}" needs at least one option.', field: field.id);
      }
      final labels = field.options.map((o) => o.label.trim().toLowerCase()).toList();
      if (labels.toSet().length != labels.length) {
        error('"${field.label}" has two options with the same text.', field: field.id);
      }
      if (field.type == FieldType.unknown) {
        warn('"${field.label}" has a question type this app doesn\'t know.', field: field.id);
      }
    }
  }

  // Conditions must point at real questions that come EARLIER in the form.
  final inputIds = {for (final r in definition.inputFields) r.field.id};
  final order = <String, int>{};
  var position = 0;
  for (final section in definition.sections) {
    for (final field in section.fields) {
      order[field.id] = position++;
    }
  }
  void checkCondition(
    ConditionGroup? group,
    String ownerLabel,
    int ownerPosition, {
    String? field,
    String? section,
  }) {
    for (final rule in group?.rules ?? const <ConditionRule>[]) {
      if (rule.fieldId == field) {
        warn('"$ownerLabel" depends on itself.', field: field, section: section);
      } else if (!order.containsKey(rule.fieldId)) {
        warn(
          '"$ownerLabel" depends on a question that no longer exists.',
          field: field,
          section: section,
        );
      } else if (!inputIds.contains(rule.fieldId)) {
        warn('"$ownerLabel" depends on text that takes no answer.', field: field, section: section);
      } else if (order[rule.fieldId]! >= ownerPosition) {
        warn(
          '"$ownerLabel" depends on a question that comes after it.',
          field: field,
          section: section,
        );
      } else if (rule.operator.needsValue && (rule.value ?? '').trim().isEmpty) {
        warn('A rule on "$ownerLabel" has no value yet.', field: field, section: section);
      }
    }
  }

  for (final section in definition.sections) {
    final first = section.fields.isEmpty ? position : order[section.fields.first.id]!;
    checkCondition(section.condition, section.title, first, section: section.id);
    for (final field in section.fields) {
      checkCondition(field.condition, field.label, order[field.id]!, field: field.id);
    }
  }

  if (definition.scoringEnabled && definition.gradeBands.isNotEmpty) {
    final problems = validateGradeBands(definition.gradeBands);
    if (problems.gaps.isNotEmpty) warn('Some scores fall between grade bands.');
    if (problems.overlaps.isNotEmpty) warn('Some grade bands overlap.');
    if (problems.inverted.isNotEmpty) warn('A grade band has its minimum above its maximum.');
  }
  return issues;
}
