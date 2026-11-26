import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  List<String> messages(FormDefinition d) => [for (final i in checkDefinition(d)) i.toString()];

  test('the sample forms are clean', () {
    expect(checkDefinition(fire), isEmpty);
    expect(checkDefinition(kitchen), isEmpty);
  });

  test('an empty form cannot be published', () {
    final issues = checkDefinition(FormDefinition.fromJson({'title': ''}));
    expect(issues.where((i) => i.isError), hasLength(3));
  });

  test('duplicate ids, missing text and missing options are errors', () {
    final def = form([
      {'id': 'a', 'type': 'yes_no', 'label': 'A'},
      {'id': 'a', 'type': 'short_text', 'label': ''},
    ]);
    expect(
      messages(def),
      containsAll([
        'error: "A" needs at least one option.',
        'error: Question "" needs a unique id.',
        'error: A question has no text.',
      ]),
    );
  });

  test('conditions pointing at missing or later questions are warnings', () {
    final def = form([
      {
        'id': 'a',
        'type': 'short_text',
        'label': 'A',
        'condition': whenAll([rule('b', 'is_answered')]),
      },
      {
        'id': 'b',
        'type': 'short_text',
        'label': 'B',
        'condition': whenAll([rule('ghost', 'is_answered')]),
      },
      {
        'id': 'c',
        'type': 'short_text',
        'label': 'C',
        'condition': whenAll([rule('a', 'equals')]),
      },
    ]);
    expect(messages(def), [
      'warning: "A" depends on a question that comes after it.',
      'warning: "B" depends on a question that no longer exists.',
      'warning: A rule on "C" has no value yet.',
    ]);
  });
}
