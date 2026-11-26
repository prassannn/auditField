import 'package:audit_core/audit_core.dart';

/// Shorthand for building test forms from JSON, the way they're stored.
AuditField field(Map<String, Object?> json) => AuditField.fromJson(json);

FormDefinition form(
  List<Map<String, Object?>> fields, {
  bool scoring = true,
  Map<String, Object?>? sectionCondition,
  double? sectionWeight,
}) => FormDefinition.fromJson({
  'title': 'Test',
  'scoringEnabled': scoring,
  'gradeBands': [for (final b in defaultGradeBands) b.toJson()],
  'sections': [
    {
      'id': 's1',
      'title': 'Section 1',
      'weight': ?sectionWeight,
      'condition': ?sectionCondition,
      'fields': fields,
    },
  ],
});

const yesNoOptions = [
  {'id': 'y', 'label': 'Yes', 'tone': 'good', 'score': 1},
  {'id': 'n', 'label': 'No', 'tone': 'bad', 'score': 0},
];

const passFailNaOptions = [
  {'id': 'p', 'label': 'Pass', 'tone': 'good', 'score': 1},
  {'id': 'f', 'label': 'Fail', 'tone': 'bad', 'score': 0},
  {'id': 'na', 'label': 'N/A', 'tone': 'neutral'},
];

Map<String, Object?> rule(String fieldId, String op, [String? value]) => {
  'fieldId': fieldId,
  'operator': op,
  'value': ?value,
};

Map<String, Object?> whenAll(List<Map<String, Object?>> rules) => {'logic': 'all', 'rules': rules};

final fire = FormDefinition.fromJson(fireSafetyFormJson);
final kitchen = FormDefinition.fromJson(kitchenHygieneFormJson);
