import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final yesNo = field({'id': 'q', 'type': 'yes_no', 'label': 'Q', 'options': yesNoOptions});
  final pfna = field({
    'id': 'q',
    'type': 'pass_fail_na',
    'label': 'Q',
    'options': passFailNaOptions,
  });
  final temp = field({'id': 't', 'type': 'temperature', 'label': 'Chiller', 'min': 0, 'max': 5});
  final text = field({'id': 'x', 'type': 'short_text', 'label': 'X'});

  group('answerOutcome', () {
    test('choices: good tone passes, bad tone fails, N/A is neither', () {
      expect(answerOutcome(yesNo, 'Yes'), Outcome.pass);
      expect(answerOutcome(yesNo, 'no'), Outcome.fail);
      expect(answerOutcome(pfna, 'N/A'), isNull);
      expect(answerOutcome(yesNo, null), isNull);
      expect(answerOutcome(text, 'anything'), isNull, reason: 'no options, no verdict');
    });

    test('options without a tone fall back to score, then auto-fail', () {
      final f = field({
        'id': 'w',
        'type': 'dropdown',
        'label': 'W',
        'options': [
          {'id': 'a', 'label': 'Great', 'score': 3},
          {'id': 'b', 'label': 'Zero', 'score': 0},
          {'id': 'c', 'label': 'Fatal', 'autoFail': true},
        ],
      });
      expect(answerOutcome(f, 'Great'), Outcome.pass);
      expect(answerOutcome(f, 'Zero'), Outcome.fail);
      expect(answerOutcome(f, 'Fatal'), Outcome.fail);
    });

    test('temperature: inside range passes, outside fails', () {
      expect(answerOutcome(temp, 3), Outcome.pass);
      expect(answerOutcome(temp, '5'), Outcome.pass, reason: 'the edges are inside');
      expect(answerOutcome(temp, 8), Outcome.fail);
      expect(answerOutcome(temp, -1), Outcome.fail);
      final noRange = field({'id': 't', 'type': 'temperature', 'label': 'T'});
      expect(answerOutcome(noRange, 30), isNull);
    });

    test('multi-select: one bad choice fails the answer', () {
      final pests = kitchen.inputFields.firstWhere((r) => r.field.id == 'pests').field;
      expect(answerOutcome(pests, ['None seen']), Outcome.pass);
      expect(answerOutcome(pests, ['None seen', 'Droppings']), Outcome.fail);
      expect(answerOutcome(pests, <String>[]), isNull);
    });
  });

  group('evaluateRule', () {
    ConditionRule r(String op, [String? value]) =>
        ConditionGroup.fromJson(whenAll([rule('q', op, value)]))!.rules.single;

    test('equals ignores case', () {
      expect(evaluateRule(r('equals', 'yes'), yesNo, 'Yes'), isTrue);
      expect(evaluateRule(r('equals', 'No'), yesNo, 'Yes'), isFalse);
    });

    test('"is not" needs an answer first', () {
      expect(evaluateRule(r('not_equals', 'Yes'), yesNo, null), isFalse);
      expect(evaluateRule(r('not_equals', 'Yes'), yesNo, 'No'), isTrue);
      expect(evaluateRule(r('not_equals', ''), yesNo, 'No'), isFalse, reason: 'half-written rule');
    });

    test('contains / does not contain', () {
      expect(evaluateRule(r('contains', 'stair'), text, 'East Stairs'), isTrue);
      expect(evaluateRule(r('contains', 'drop'), text, ['Gnaw marks', 'Droppings']), isTrue);
      expect(evaluateRule(r('contains', ''), text, 'x'), isFalse);
      expect(evaluateRule(r('not_contains', 'lift'), text, 'East stairs'), isTrue);
      expect(evaluateRule(r('not_contains', 'lift'), text, null), isFalse);
    });

    test('number comparisons, with text numbers too', () {
      expect(evaluateRule(r('gt', '0'), text, 3), isTrue);
      expect(evaluateRule(r('gt', '0'), text, '0'), isFalse);
      expect(evaluateRule(r('gte', '0'), text, 0), isTrue);
      expect(evaluateRule(r('lt', '-18'), text, '-20'), isTrue);
      expect(evaluateRule(r('lte', '5'), text, 5.5), isFalse);
      expect(evaluateRule(r('gt', '0'), text, 'lots'), isFalse);
      expect(evaluateRule(r('gt', 'abc'), text, 3), isFalse);
    });

    test('answered / not answered / fails / passes', () {
      expect(evaluateRule(r('is_answered'), text, 'x'), isTrue);
      expect(evaluateRule(r('is_not_answered'), text, ''), isTrue);
      expect(evaluateRule(r('is_failed'), yesNo, 'No'), isTrue);
      expect(evaluateRule(r('is_passed'), yesNo, 'No'), isFalse);
      expect(evaluateRule(r('is_failed'), pfna, 'N/A'), isFalse);
    });
  });

  test('describeCondition gives a readable summary', () {
    final group = ConditionGroup.fromJson({
      'logic': 'any',
      'rules': [rule('chiller', 'is_failed'), rule('freezer', 'lte', '-18')],
    });
    final labels = {'chiller': 'Chiller', 'freezer': 'Freezer'};
    expect(
      describeCondition(group, (id) => labels[id]!),
      '"Chiller" fails OR "Freezer" is at most -18',
    );
  });
}
