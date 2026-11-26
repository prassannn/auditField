import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  test('choosing an auto-fail option is reported', () {
    final failures = autoFailures(fire, {'exits_clear': 'No'});
    expect(failures, hasLength(1));
    expect(failures.single.fieldId, 'exits_clear');
    expect(failures.single.sectionId, 'escape');
    expect(failures.single.answerLabel, 'No');
    expect(autoFailures(fire, {'exits_clear': 'Yes'}), isEmpty);
  });

  test('a temperature auto-fails only out of range and only if flagged', () {
    expect(autoFailures(kitchen, {'chiller': 8}).single.answerLabel, '8 °C');
    expect(autoFailures(kitchen, {'chiller': '4'}), isEmpty);
    expect(autoFailures(kitchen, {'freezer': -5}), isEmpty, reason: 'freezer is not flagged');
  });

  test('hidden questions never auto-fail', () {
    final def = form([
      {'id': 'gate', 'type': 'yes_no', 'label': 'Gate', 'options': yesNoOptions},
      {
        'id': 'x',
        'type': 'yes_no',
        'label': 'X',
        'condition': whenAll([rule('gate', 'equals', 'Yes')]),
        'options': [
          {'id': 'n', 'label': 'No', 'autoFail': true},
        ],
      },
    ]);
    expect(autoFailures(def, {'gate': 'No', 'x': 'No'}), isEmpty);
    expect(autoFailures(def, {'gate': 'Yes', 'x': 'No'}), hasLength(1));
  });

  test('two flagged choices on one question are one finding', () {
    final def = form([
      {
        'id': 'm',
        'type': 'multi_select',
        'label': 'M',
        'options': [
          {'id': 'a', 'label': 'A', 'autoFail': true},
          {'id': 'b', 'label': 'B', 'autoFail': true},
        ],
      },
    ]);
    expect(
      autoFailures(def, {
        'm': ['A', 'B'],
      }),
      hasLength(1),
    );
  });
}
