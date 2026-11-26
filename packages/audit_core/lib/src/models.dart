/// The form model: what a checklist is made of.
///
/// Mirrors auditForm's `FormDefinition` (components/form-builder/types.ts),
/// keeping only what FieldAudit uses. Every class is immutable and converts
/// to/from plain JSON, because definitions are stored in Postgres (jsonb),
/// in the phone's database and sent over the network.
library;

import 'package:meta/meta.dart';

import 'json.dart';

/// Every kind of question. `wire` is the name used in JSON.
enum FieldType {
  // Basic
  shortText('short_text'),
  paragraph('paragraph'),
  number('number'),
  email('email'),
  phone('phone'),
  url('url'),
  date('date'),
  time('time'),
  // Choice
  dropdown('dropdown'),
  multiSelect('multi_select'),
  radio('radio'),
  checkboxGroup('checkbox_group'),
  yesNo('yes_no'),
  passFailNa('pass_fail_na'),
  rating('rating'),
  scale('scale'),
  slider('slider'),
  // Audit
  compliance('compliance'),
  severity('severity'),
  weightedScore('weighted_score'),
  temperature('temperature'),
  // Media & sign-off
  photo('photo'),
  signature('signature'),
  location('location'),
  barcode('barcode'),
  // Structure: these hold no answer
  instruction('instruction'),
  sectionHeader('section_header'),
  pageBreak('page_break'),

  /// A type this version of the code doesn't know (e.g. from a newer app).
  /// Treated as a normal question rather than silently dropped.
  unknown('unknown');

  const FieldType(this.wire);
  final String wire;

  static FieldType fromWire(Object? raw) =>
      values.firstWhere((t) => t.wire == raw, orElse: () => FieldType.unknown);

  /// False for structural types, which only display text.
  bool get isInput => this != instruction && this != sectionHeader && this != pageBreak;

  /// Answer is a list of option labels.
  bool get isMultiChoice => this == multiSelect || this == checkboxGroup;
}

/// Colour hint on an option, which also decides pass/fail.
enum OptionTone {
  good,
  warn,
  bad,
  neutral;

  static OptionTone? fromWire(Object? raw) => values.where((t) => t.name == raw).firstOrNull;
}

@immutable
class FieldOption {
  const FieldOption({
    required this.id,
    required this.label,
    this.score,
    this.tone,
    this.autoFail = false,
  });

  factory FieldOption.fromJson(Map<String, Object?> json) => FieldOption(
    id: readString(json['id']) ?? '',
    label: readString(json['label']) ?? '',
    score: readNum(json['score']),
    tone: OptionTone.fromWire(json['tone']),
    autoFail: readTrue(json['autoFail']),
  );

  final String id;

  /// What the inspector sees AND what is stored as the answer.
  final String label;

  /// Points earned when chosen. Null = unscored (e.g. "N/A").
  final double? score;
  final OptionTone? tone;

  /// Choosing this fails the whole audit, whatever the score.
  final bool autoFail;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    if (score != null) 'score': score,
    if (tone != null) 'tone': tone!.name,
    if (autoFail) 'autoFail': true,
  };
}

/// Show-if operators. `needsValue` = compares against the rule's value.
enum ConditionOperator {
  equals('equals', 'is', needsValue: true),
  notEquals('not_equals', 'is not', needsValue: true),
  contains('contains', 'contains', needsValue: true),
  notContains('not_contains', 'does not contain', needsValue: true),
  gt('gt', 'is greater than', needsValue: true),
  gte('gte', 'is at least', needsValue: true),
  lt('lt', 'is less than', needsValue: true),
  lte('lte', 'is at most', needsValue: true),
  isAnswered('is_answered', 'is answered'),
  isNotAnswered('is_not_answered', 'is not answered'),
  isFailed('is_failed', 'fails'),
  isPassed('is_passed', 'passes');

  const ConditionOperator(this.wire, this.label, {this.needsValue = false});
  final String wire;

  /// Human wording, e.g. `"Fire exits clear?" is No`.
  final String label;
  final bool needsValue;

  /// Unknown operators read as `equals` (same as auditForm).
  static ConditionOperator fromWire(Object? raw) =>
      values.firstWhere((o) => o.wire == raw, orElse: () => equals);
}

@immutable
class ConditionRule {
  const ConditionRule({required this.fieldId, required this.operator, this.value});

  /// The question whose answer is tested (the "controller").
  final String fieldId;
  final ConditionOperator operator;

  /// Compared as text (ignoring case) or as a number, depending on operator.
  final String? value;

  Map<String, Object?> toJson() => {
    'fieldId': fieldId,
    'operator': operator.wire,
    if (value != null) 'value': value,
  };
}

/// Rules joined by ALL (and) or ANY (or).
@immutable
class ConditionGroup {
  const ConditionGroup({required this.matchAll, required this.rules});

  /// Most rules one group may hold.
  static const maxRules = 20;

  /// Reads a stored condition, or returns null for "no condition".
  /// Junk is dropped: rules without a field id are skipped, and a group
  /// left with no rules is no condition at all.
  static ConditionGroup? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final rules = <ConditionRule>[];
    for (final r in readObjects(raw['rules']).take(maxRules)) {
      final fieldId = readString(r['fieldId']);
      if (fieldId == null || fieldId.isEmpty) continue;
      final value = r['value'];
      rules.add(
        ConditionRule(
          fieldId: fieldId,
          operator: ConditionOperator.fromWire(r['operator']),
          value: value == null ? null : '$value',
        ),
      );
    }
    if (rules.isEmpty) return null;
    return ConditionGroup(matchAll: raw['logic'] != 'any', rules: rules);
  }

  /// true = ALL rules must hold, false = ANY one is enough.
  final bool matchAll;
  final List<ConditionRule> rules;

  Map<String, Object?> toJson() => {
    'logic': matchAll ? 'all' : 'any',
    'rules': [for (final r in rules) r.toJson()],
  };
}

/// "When this question fails, also require…" (checked at submit).
@immutable
class RequireOnFail {
  const RequireOnFail({this.photo = false, this.comment = false, this.action = false});

  static RequireOnFail? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final r = RequireOnFail(
      photo: readTrue(raw['photo']),
      comment: readTrue(raw['comment']),
      action: readTrue(raw['action']),
    );
    return r.isEmpty ? null : r;
  }

  final bool photo;
  final bool comment;
  final bool action;

  bool get isEmpty => !photo && !comment && !action;

  Map<String, Object?> toJson() => {
    if (photo) 'photo': true,
    if (comment) 'comment': true,
    if (action) 'action': true,
  };
}

enum TemperatureUnit { c, f }

/// One question.
@immutable
class AuditField {
  const AuditField({
    required this.id,
    required this.type,
    required this.label,
    this.help,
    this.placeholder,
    this.required = false,
    this.weight,
    this.options = const [],
    this.allowPhoto = false,
    this.allowComment = false,
    this.allowAction = false,
    this.maxPhotos,
    this.min,
    this.max,
    this.step,
    this.unit = TemperatureUnit.c,
    this.autoFail = false,
    this.condition,
    this.requireOnFail,
    this.defaultActionText,
  });

  factory AuditField.fromJson(Map<String, Object?> json) => AuditField(
    id: readString(json['id']) ?? '',
    type: FieldType.fromWire(json['type']),
    label: readString(json['label']) ?? '',
    help: readString(json['help']),
    placeholder: readString(json['placeholder']),
    required: readTrue(json['required']),
    weight: readNum(json['weight']),
    options: [for (final o in readObjects(json['options'])) FieldOption.fromJson(o)],
    allowPhoto: readTrue(json['allowPhoto']),
    allowComment: readTrue(json['allowComment']),
    allowAction: readTrue(json['allowAction']),
    maxPhotos: readNum(json['maxPhotos'])?.toInt(),
    min: readNum(json['min']),
    max: readNum(json['max']),
    step: readNum(json['step']),
    unit: json['unit'] == 'F' ? TemperatureUnit.f : TemperatureUnit.c,
    autoFail: readTrue(json['autoFail']),
    condition: ConditionGroup.fromJson(json['condition']),
    requireOnFail: RequireOnFail.fromJson(json['requireOnFail']),
    defaultActionText: readString(json['defaultActionText']),
  );

  final String id;
  final FieldType type;
  final String label;
  final String? help;
  final String? placeholder;
  final bool required;

  /// Multiplies this question's points (default 1).
  final double? weight;
  final List<FieldOption> options;

  // Per-question extras the inspector can add.
  final bool allowPhoto;
  final bool allowComment;
  final bool allowAction;

  /// Most photos allowed (1–20, default 10).
  final int? maxPhotos;

  /// number/rating/scale/slider bounds, or a temperature's acceptable range.
  final double? min;
  final double? max;
  final double? step;
  final TemperatureUnit unit;

  /// temperature only: an out-of-range reading fails the whole audit.
  final bool autoFail;

  /// Show this question only when the condition holds.
  final ConditionGroup? condition;
  final RequireOnFail? requireOnFail;

  /// Pre-fills the corrective action text when this question fails.
  final String? defaultActionText;

  /// Photos this question accepts, clamped to 1–20.
  int get photoLimit => (maxPhotos ?? 10).clamp(1, 20);

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.wire,
    'label': label,
    if (help != null) 'help': help,
    if (placeholder != null) 'placeholder': placeholder,
    if (required) 'required': true,
    if (weight != null) 'weight': weight,
    if (options.isNotEmpty) 'options': [for (final o in options) o.toJson()],
    if (allowPhoto) 'allowPhoto': true,
    if (allowComment) 'allowComment': true,
    if (allowAction) 'allowAction': true,
    if (maxPhotos != null) 'maxPhotos': maxPhotos,
    if (min != null) 'min': min,
    if (max != null) 'max': max,
    if (step != null) 'step': step,
    if (type == FieldType.temperature) 'unit': unit == TemperatureUnit.f ? 'F' : 'C',
    if (autoFail) 'autoFail': true,
    if (condition != null) 'condition': condition!.toJson(),
    if (requireOnFail != null) 'requireOnFail': requireOnFail!.toJson(),
    if (defaultActionText != null) 'defaultActionText': defaultActionText,
  };
}

@immutable
class FormSection {
  const FormSection({
    required this.id,
    required this.title,
    this.description,
    this.weight,
    this.condition,
    this.fields = const [],
  });

  factory FormSection.fromJson(Map<String, Object?> json) => FormSection(
    id: readString(json['id']) ?? '',
    title: readString(json['title']) ?? '',
    description: readString(json['description']),
    weight: readNum(json['weight']),
    condition: ConditionGroup.fromJson(json['condition']),
    fields: [for (final f in readObjects(json['fields'])) AuditField.fromJson(f)],
  );

  final String id;
  final String title;
  final String? description;

  /// Multiplies the points of every question in this section (default 1).
  final double? weight;

  /// Hides the whole section when it doesn't hold.
  final ConditionGroup? condition;
  final List<AuditField> fields;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    if (description != null) 'description': description,
    if (weight != null) 'weight': weight,
    if (condition != null) 'condition': condition!.toJson(),
    'fields': [for (final f in fields) f.toJson()],
  };
}

/// A named score range, e.g. "Good" = 75–90 %.
@immutable
class GradeBand {
  const GradeBand({
    required this.id,
    required this.label,
    required this.min,
    required this.max,
    required this.color,
  });

  /// Null when any of the five keys is missing or invalid.
  static GradeBand? fromJson(Map<String, Object?> json) {
    final id = readString(json['id']);
    final label = readString(json['label']);
    final color = readString(json['color']);
    final min = readNum(json['min']);
    final max = readNum(json['max']);
    if (id == null || label == null || label.trim().isEmpty) return null;
    if (color == null || min == null || max == null) return null;
    return GradeBand(id: id, label: label, min: min, max: max, color: color);
  }

  final String id;
  final String label;
  final double min;
  final double max;

  /// Hex colour, e.g. `#15803d`.
  final String color;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'min': min,
    'max': max,
    'color': color,
  };
}

/// Offered by the builder when scoring is switched on.
const defaultGradeBands = [
  GradeBand(id: 'excellent', label: 'Excellent', min: 90, max: 100, color: '#15803d'),
  GradeBand(id: 'good', label: 'Good', min: 75, max: 90, color: '#65a30d'),
  GradeBand(id: 'improve', label: 'Needs improvement', min: 50, max: 75, color: '#b45309'),
  GradeBand(id: 'fail', label: 'Fail', min: 0, max: 50, color: '#be123c'),
];

/// A question together with the section it sits in.
typedef FieldRef = ({AuditField field, FormSection section});

/// A whole checklist.
@immutable
class FormDefinition {
  const FormDefinition({
    required this.title,
    this.description,
    this.scoringEnabled = false,
    this.gradeBands = const [],
    this.sections = const [],
  });

  factory FormDefinition.fromJson(Map<String, Object?> json) => FormDefinition(
    title: readString(json['title']) ?? '',
    description: readString(json['description']),
    scoringEnabled: readTrue(json['scoringEnabled']),
    gradeBands: [
      // `?x` = "add x only if it isn't null" (null-aware element).
      for (final b in readObjects(json['gradeBands'])) ?GradeBand.fromJson(b),
    ],
    sections: [for (final s in readObjects(json['sections'])) FormSection.fromJson(s)],
  );

  final String title;
  final String? description;
  final bool scoringEnabled;
  final List<GradeBand> gradeBands;
  final List<FormSection> sections;

  /// Every question that takes an answer, in document order.
  Iterable<FieldRef> get inputFields sync* {
    for (final section in sections) {
      for (final field in section.fields) {
        if (field.type.isInput) yield (field: field, section: section);
      }
    }
  }

  Map<String, Object?> toJson() => {
    'title': title,
    if (description != null) 'description': description,
    if (scoringEnabled) 'scoringEnabled': true,
    if (gradeBands.isNotEmpty) 'gradeBands': [for (final b in gradeBands) b.toJson()],
    'sections': [for (final s in sections) s.toJson()],
  };
}
