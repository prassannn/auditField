import 'dart:convert';

import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('sample forms survive a JSON round trip unchanged', () {
    for (final json in [fireSafetyFormJson, kitchenHygieneFormJson]) {
      final once = FormDefinition.fromJson(json).toJson();
      final twice = FormDefinition.fromJson(jsonDecode(jsonEncode(once)) as Map<String, Object?>)
          .toJson();
      expect(jsonEncode(twice), jsonEncode(once));
    }
  });

  test('inputFields skips structural fields', () {
    final ids = fire.inputFields.map((r) => r.field.id);
    expect(ids, isNot(contains('signoff_note')));
    expect(ids.first, 'exits_clear');
    expect(fire.inputFields.firstWhere((r) => r.field.id == 'gps').section.id, 'signoff');
  });

  group('defensive parsing', () {
    test('unknown field type is kept as an input question', () {
      final f = field({'id': 'x', 'type': 'hologram', 'label': 'X'});
      expect(f.type, FieldType.unknown);
      expect(f.type.isInput, isTrue);
    });

    test('wrong types and junk entries are ignored', () {
      final f = field({
        'id': 'x',
        'type': 'yes_no',
        'label': 42, // not a string
        'options': [
          'junk',
          {'id': 'y', 'label': 'Yes', 'score': '1', 'autoFail': 'true'},
        ],
      });
      expect(f.label, '');
      expect(f.options, hasLength(1));
      expect(f.options.single.score, isNull, reason: '"1" is text, not a number');
      expect(f.options.single.autoFail, isFalse, reason: 'only literal true counts');
    });

    test('conditions: bad rules dropped, unknown operator reads as equals', () {
      final group = ConditionGroup.fromJson({
        'logic': 'any',
        'rules': [
          {'operator': 'equals', 'value': 'x'}, // no fieldId
          {'fieldId': 'a', 'operator': 'sounds_like', 'value': 'x'},
          {'fieldId': 'b', 'operator': 'gt', 'value': 5},
        ],
      })!;
      expect(group.matchAll, isFalse);
      expect(group.rules.map((r) => r.fieldId), ['a', 'b']);
      expect(group.rules.first.operator, ConditionOperator.equals);
      expect(group.rules.last.value, '5', reason: 'values are kept as text');
      expect(ConditionGroup.fromJson({'rules': []}), isNull);
      expect(ConditionGroup.fromJson('nonsense'), isNull);
    });

    test('a condition keeps at most 20 rules', () {
      final group = ConditionGroup.fromJson({
        'rules': [for (var i = 0; i < 30; i++) rule('f$i', 'is_answered')],
      })!;
      expect(group.rules, hasLength(ConditionGroup.maxRules));
    });

    test('invalid grade bands are dropped', () {
      final def = FormDefinition.fromJson({
        'title': 'T',
        'gradeBands': [
          {'id': 'ok', 'label': 'OK', 'min': 0, 'max': 100, 'color': '#000'},
          {'id': 'no-colour', 'label': 'X', 'min': 0, 'max': 1},
          {'id': 'blank', 'label': '  ', 'min': 0, 'max': 1, 'color': '#000'},
        ],
      });
      expect(def.gradeBands.map((b) => b.id), ['ok']);
    });

    test('photoLimit is clamped to 1–20', () {
      expect(field({'id': 'a', 'type': 'photo', 'label': 'A'}).photoLimit, 10);
      expect(field({'id': 'a', 'type': 'photo', 'label': 'A', 'maxPhotos': 99}).photoLimit, 20);
      expect(field({'id': 'a', 'type': 'photo', 'label': 'A', 'maxPhotos': 0}).photoLimit, 1);
    });
  });
}
