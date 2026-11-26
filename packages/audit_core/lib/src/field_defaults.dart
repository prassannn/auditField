/// What a NEW question of each type starts with in the form builder.
/// Port of auditForm's field registry defaults: a yes/no question already
/// scores (Yes = 1, No = 0), pass/fail has an unscored N/A, and so on.
library;

import 'dart:math';

import 'models.dart';

/// The types the FieldAudit builder offers, in menu order.
const builderFieldTypes = [
  FieldType.yesNo,
  FieldType.passFailNa,
  FieldType.compliance,
  FieldType.shortText,
  FieldType.paragraph,
  FieldType.number,
  FieldType.temperature,
  FieldType.dropdown,
  FieldType.multiSelect,
  FieldType.rating,
  FieldType.slider,
  FieldType.date,
  FieldType.time,
  FieldType.photo,
  FieldType.signature,
  FieldType.location,
  FieldType.barcode,
  FieldType.email,
  FieldType.phone,
  FieldType.instruction,
];

/// Human name for a type, e.g. "Pass / Fail / N/A".
String fieldTypeLabel(FieldType type) => switch (type) {
  FieldType.yesNo => 'Yes / No',
  FieldType.passFailNa => 'Pass / Fail / N/A',
  FieldType.compliance => 'Compliant / Non-compliant',
  FieldType.shortText => 'Short text',
  FieldType.paragraph => 'Long text',
  FieldType.number => 'Number',
  FieldType.temperature => 'Temperature',
  FieldType.dropdown => 'Single choice',
  FieldType.radio => 'Single choice (radio)',
  FieldType.multiSelect => 'Multiple choice',
  FieldType.checkboxGroup => 'Checkboxes',
  FieldType.rating => 'Rating (stars)',
  FieldType.scale => 'Scale 0–10',
  FieldType.slider => 'Slider',
  FieldType.date => 'Date',
  FieldType.time => 'Time',
  FieldType.photo => 'Photo',
  FieldType.signature => 'Signature',
  FieldType.location => 'GPS location',
  FieldType.barcode => 'Barcode / QR',
  FieldType.email => 'Email',
  FieldType.phone => 'Phone',
  FieldType.url => 'Web link',
  FieldType.instruction => 'Instruction text',
  FieldType.sectionHeader => 'Sub-heading',
  FieldType.pageBreak => 'Page break',
  FieldType.severity => 'Severity',
  FieldType.weightedScore => 'Weighted score',
  FieldType.unknown => 'Unknown',
};

final _random = Random();

/// A short id like `q_k3x9wz` that isn't in [taken].
String newId(String prefix, Set<String> taken) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  while (true) {
    final id = '${prefix}_${List.generate(6, (_) => chars[_random.nextInt(chars.length)]).join()}';
    if (!taken.contains(id)) return id;
  }
}

Map<String, Object?> _option(String id, String label, {String? tone, num? score}) => {
  'id': id,
  'label': label,
  'tone': ?tone,
  'score': ?score,
};

/// JSON for a brand-new question of [type].
Map<String, Object?> defaultFieldJson(FieldType type, String id) {
  final base = <String, Object?>{
    'id': id,
    'type': type.wire,
    'label': '',
    'required': type.isInput,
  };
  switch (type) {
    case FieldType.yesNo:
      base['options'] = [
        _option('yes', 'Yes', tone: 'good', score: 1),
        _option('no', 'No', tone: 'bad', score: 0),
      ];
      base['allowPhoto'] = true;
      base['allowComment'] = true;
      base['allowAction'] = true;
    case FieldType.passFailNa:
      base['options'] = [
        _option('pass', 'Pass', tone: 'good', score: 1),
        _option('fail', 'Fail', tone: 'bad', score: 0),
        _option('na', 'N/A', tone: 'neutral'),
      ];
      base['allowPhoto'] = true;
      base['allowComment'] = true;
      base['allowAction'] = true;
    case FieldType.compliance:
      base['options'] = [
        _option('c', 'Compliant', tone: 'good', score: 1),
        _option('nc', 'Non-compliant', tone: 'bad', score: 0),
        _option('na', 'N/A', tone: 'neutral'),
      ];
      base['allowPhoto'] = true;
      base['allowComment'] = true;
      base['allowAction'] = true;
    case FieldType.dropdown || FieldType.radio || FieldType.multiSelect || FieldType.checkboxGroup:
      base['options'] = [_option('o1', 'Option 1'), _option('o2', 'Option 2')];
    case FieldType.temperature:
      // A chiller: the commonest temperature check (as in auditForm).
      base['unit'] = 'C';
      base['min'] = 0;
      base['max'] = 5;
    case FieldType.rating:
      base['max'] = 5;
    case FieldType.slider:
      base['min'] = 0;
      base['max'] = 100;
      base['step'] = 1;
    case FieldType.instruction || FieldType.sectionHeader || FieldType.pageBreak:
      base.remove('required');
    default:
      break;
  }
  return base;
}

/// JSON for a brand-new, empty section.
Map<String, Object?> defaultSectionJson(String id, {String title = 'New section'}) => {
  'id': id,
  'title': title,
  'fields': <Object?>[],
};

/// Every id used anywhere in a form definition (JSON).
Set<String> idsInDefinition(Map<String, Object?> definition) => {
  for (final s in (definition['sections'] as List? ?? const [])) ...[
    '${(s as Map)['id']}',
    for (final f in (s['fields'] as List? ?? const [])) '${(f as Map)['id']}',
  ],
};
