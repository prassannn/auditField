import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('fire safety form', () {
    test('blank audit shows only the unconditional questions', () {
      expect(visibleFieldIds(fire, {}), {
        'exits_clear',
        'emergency_lights',
        'extinguisher_count',
        'gps',
        'signature',
      });
    });

    test('answering "No" reveals the follow-up question', () {
      expect(visibleFieldIds(fire, {'exits_clear': 'No'}), contains('blocked_exit'));
      expect(visibleFieldIds(fire, {'exits_clear': 'Yes'}), isNot(contains('blocked_exit')));
    });

    test('chained conditions open one after another', () {
      final visible = visibleFieldIds(fire, {
        'extinguisher_count': 3,
        'extinguishers_serviced': 'Pass',
      });
      expect(visible, containsAll(['extinguishers_serviced', 'last_service']));
    });

    test('CASCADE: hiding a question also hides questions that depend on it', () {
      // The inspector answered "Pass", then changed the count to 0. "Pass" is
      // still stored, but it's now hidden, so nothing may depend on it.
      final visible = visibleFieldIds(fire, {
        'extinguisher_count': 0,
        'extinguishers_serviced': 'Pass',
      });
      expect(visible, isNot(contains('extinguishers_serviced')));
      expect(visible, isNot(contains('last_service')));
    });
  });

  group('kitchen form: a whole section with a condition', () {
    test('hidden until something fails', () {
      final r = resolveVisibility(kitchen, {
        'surfaces': 'Compliant',
        'pests': ['None seen'],
      });
      expect(r.hiddenSectionIds, {'deep_clean'});
      expect(r.visibleFieldIds, isNot(contains('deep_clean_booked')));
    });

    test('ANY rule failing shows it', () {
      for (final answers in [
        {'surfaces': 'Non-compliant'},
        {
          'pests': ['Droppings'],
        },
      ]) {
        final r = resolveVisibility(kitchen, answers);
        expect(r.hiddenSectionIds, isEmpty);
        expect(r.visibleFieldIds, containsAll(['deep_clean_booked', 'cleaning_log']));
      }
    });
  });

  test('a rule pointing at a missing question is ignored (question stays visible)', () {
    final def = form([
      {
        'id': 'a',
        'type': 'short_text',
        'label': 'A',
        'condition': whenAll([rule('ghost', 'equals', 'x')]),
      },
    ]);
    expect(visibleFieldIds(def, {}), {'a'});
  });

  test('a rule pointing at an instruction is ignored too', () {
    final def = form([
      {'id': 'note', 'type': 'instruction', 'label': 'Read me'},
      {
        'id': 'a',
        'type': 'short_text',
        'label': 'A',
        'condition': whenAll([rule('note', 'is_answered')]),
      },
    ]);
    expect(visibleFieldIds(def, {}), {'a'});
  });

  test('a cycle of rules terminates', () {
    final def = form([
      {
        'id': 'a',
        'type': 'short_text',
        'label': 'A',
        'condition': whenAll([rule('b', 'equals', 'x')]),
      },
      {
        'id': 'b',
        'type': 'short_text',
        'label': 'B',
        'condition': whenAll([rule('a', 'equals', 'y')]),
      },
    ]);
    expect(visibleFieldIds(def, {}), isEmpty);
    expect(visibleFieldIds(def, {'a': 'y', 'b': 'x'}), {'a', 'b'}, reason: 'self-consistent');
  });

  group('progress counts only visible questions', () {
    test('overall', () {
      expect(answeredProgress(fire, {}), (answered: 0, total: 5, percent: 0));
      // "No" reveals one more question: 1 of 6 answered.
      expect(answeredProgress(fire, {'exits_clear': 'No'}), (answered: 1, total: 6, percent: 17));
    });

    test('per section, skipping sections with nothing visible', () {
      final sections = sectionProgress(kitchen, {'chiller': 3});
      expect(sections.map((s) => s.sectionId), ['cold', 'clean']);
      expect(sections.first.answered, 1);
      expect(sections.first.total, 2);
      expect(sections.first.percent, 50);
    });

    test('empty form is 0 %, not NaN', () {
      expect(answeredProgress(form([]), {}).percent, 0);
    });
  });
}
