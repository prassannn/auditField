import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  group('fire safety', () {
    test('everything good scores 100 %; the double-weight section counts twice', () {
      final r = scoreAudit(fire, {
        'exits_clear': 'Yes',
        'emergency_lights': 'Pass',
        'extinguisher_count': 3,
        'extinguishers_serviced': 'Pass',
      })!;
      expect((r.score, r.maxScore, r.scorePercent), (4.0, 4.0, 100.0));
      expect(r.bySection.map((s) => (s.sectionId, s.score, s.maxScore)), [
        ('escape', 2.0, 2.0),
        ('extinguishers', 2.0, 2.0),
      ]);
    });

    test('N/A is left out completely, not counted as zero', () {
      final r = scoreAudit(fire, {
        'exits_clear': 'Yes',
        'emergency_lights': 'N/A',
        'extinguisher_count': 2,
        'extinguishers_serviced': 'Fail',
      })!;
      // exits 1/1 + lights (excluded) + serviced 0/2 → 1/3
      expect((r.score, r.maxScore, r.scorePercent), (1.0, 3.0, 33.33));
    });

    test('unanswered visible questions count as zero; hidden ones not at all', () {
      final r = scoreAudit(fire, {})!;
      // exits 0/1 + lights 0/1; "serviced" is hidden (no count yet)
      expect((r.score, r.maxScore, r.scorePercent), (0.0, 2.0, 0.0));
    });
  });

  group('kitchen (temperatures)', () {
    test('readings in range earn full marks', () {
      final r = scoreAudit(kitchen, {'chiller': 3, 'freezer': -20, 'surfaces': 'Compliant'})!;
      expect((r.score, r.maxScore), (4.0, 4.0));
    });

    test('out of range earns nothing, and the follow-up section joins in', () {
      final r = scoreAudit(kitchen, {'chiller': 8, 'freezer': '-10', 'surfaces': 'Non-compliant'})!;
      // chiller 0/1 + freezer 0/1 + surfaces 0/2 + deep clean (unanswered) 0/1
      expect((r.score, r.maxScore, r.scorePercent), (0.0, 5.0, 0.0));
    });

    test('a non-number reading counts as unanswered', () {
      final r = scoreAudit(kitchen, {'chiller': 'warm', 'freezer': -20, 'surfaces': 'Compliant'})!;
      expect((r.score, r.maxScore), (3.0, 4.0));
    });
  });

  test('scoring switched off gives null', () {
    expect(scoreAudit(form([], scoring: false), {}), isNull);
  });

  test('a form with nothing scorable has no percentage', () {
    final r = scoreAudit(
      form([
        {'id': 'a', 'type': 'short_text', 'label': 'A'},
      ]),
      {'a': 'x'},
    )!;
    expect(r.scorePercent, isNull);
  });

  test('question weight × section weight', () {
    final def = form([
      {'id': 'q', 'type': 'yes_no', 'label': 'Q', 'weight': 3, 'options': yesNoOptions},
    ], sectionWeight: 2);
    final r = scoreAudit(def, {'q': 'Yes'})!;
    expect((r.score, r.maxScore), (6.0, 6.0));
    expect(fieldScores(def, {'q': 'Yes'}).single.weight, 6.0);
  });

  test('multi-select: max = all positive scores, earned = chosen scores', () {
    final def = form([
      {
        'id': 'm',
        'type': 'multi_select',
        'label': 'M',
        'options': [
          {'id': 'a', 'label': 'A', 'score': 2},
          {'id': 'b', 'label': 'B', 'score': 3},
          {'id': 'c', 'label': 'C', 'score': -1},
        ],
      },
    ]);
    final r = scoreAudit(def, {
      'm': ['A', 'C'],
    })!;
    expect((r.score, r.maxScore), (1.0, 5.0));
  });

  test('options whose best score is 0 make the question unscored', () {
    final def = form([
      {
        'id': 'q',
        'type': 'dropdown',
        'label': 'Q',
        'options': [
          {'id': 'a', 'label': 'A', 'score': 0},
        ],
      },
    ]);
    expect(fieldScores(def, {'q': 'A'}).single.scored, isFalse);
  });
}
