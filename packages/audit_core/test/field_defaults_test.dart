import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

void main() {
  test('every builder type produces a valid question', () {
    for (final type in builderFieldTypes) {
      final field = AuditField.fromJson(defaultFieldJson(type, 'q1'));
      expect(field.type, type);
      if (type.isInput) expect(field.required, isTrue, reason: '$type');
    }
  });

  test('yes/no scores and fails by default; N/A is unscored', () {
    final yesNo = AuditField.fromJson(defaultFieldJson(FieldType.yesNo, 'q'));
    expect(answerOutcome(yesNo, 'No'), Outcome.fail);
    final pfna = AuditField.fromJson(defaultFieldJson(FieldType.passFailNa, 'q'));
    expect(pfna.options.last.score, isNull);
  });

  test('a form built from defaults passes the checker once labelled', () {
    final definition = {
      'title': 'New',
      'sections': [
        {
          ...defaultSectionJson('s1'),
          'fields': [
            for (final (i, type) in builderFieldTypes.indexed)
              {...defaultFieldJson(type, 'q$i'), 'label': 'Q$i'},
          ],
        },
      ],
    };
    expect(checkDefinition(FormDefinition.fromJson(definition)).where((i) => i.isError), isEmpty);
  });

  test('new ids never collide', () {
    final taken = {for (var i = 0; i < 500; i++) newId('q', const {})};
    final fresh = newId('q', taken);
    expect(taken.contains(fresh), isFalse);
    expect(fresh, matches(RegExp(r'^q_[a-z0-9]{6}$')));
  });

  test('idsInDefinition finds section and question ids', () {
    expect(
      idsInDefinition(fireSafetyFormJson),
      containsAll(['escape', 'exits_clear', 'signature']),
    );
  });
}
