import 'package:audit_core/audit_core.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  AuditRecord audit(DateTime at, Answers answers, {String? site}) {
    final r = evaluateAudit(fire, answers);
    return AuditRecord(
      submittedAt: at,
      definition: fire,
      answers: answers,
      siteName: site,
      scorePercent: r.scorePercent,
      gradeLabel: r.grade?.label,
      autoFailed: r.autoFailed,
    );
  }

  const good = {'exits_clear': 'Yes', 'emergency_lights': 'Pass', 'extinguisher_count': 0};
  const bad = {'exits_clear': 'No', 'emergency_lights': 'Fail', 'extinguisher_count': 0};

  final s = summarize(
    audits: [
      audit(DateTime(2026, 11, 2, 10), good, site: 'Floor 1'), // Monday
      audit(DateTime(2026, 11, 4, 10), bad, site: 'Floor 2'),
      audit(DateTime(2026, 11, 12, 10), good, site: 'Floor 2'),
      audit(DateTime(2026, 10, 1), bad, site: 'Floor 1'), // before the range
    ],
    actions: const [
      ActionRecord(status: 'open', dueDate: '2026-11-10'), // overdue on the 20th
      ActionRecord(status: 'submitted'),
      ActionRecord(status: 'done', dueDate: '2026-11-01'), // done: never overdue
    ],
    from: DateTime(2026, 11, 1),
    to: DateTime(2026, 11, 21),
    today: DateTime(2026, 11, 20),
  );

  test('totals, average and auto-fails count only the date range', () {
    expect((s.audits, s.averageScore, s.autoFailed), (3, 66.67, 1));
    expect(s.byGrade.first, (label: 'Excellent', count: 2));
  });

  test('sites: weakest first', () {
    expect(s.bySite.map((x) => (x.label, x.average)), [('Floor 2', 50.0), ('Floor 1', 100.0)]);
  });

  test('weekly buckets start on Monday and include empty weeks', () {
    expect(s.weekly.map((w) => (w.weekStart, w.count)), [
      (DateTime(2026, 10, 26), 0),
      (DateTime(2026, 11, 2), 2),
      (DateTime(2026, 11, 9), 1),
      (DateTime(2026, 11, 16), 0),
    ]);
  });

  test('most-failed questions (only answered, visible ones count)', () {
    expect(s.failingQuestions.map((q) => (q.label, q.failed, q.answered)), [
      ('Are all fire exits clear of obstructions?', 1, 3),
      ('Emergency lighting working?', 1, 3),
    ]);
  });

  test('actions, with overdue ones counted separately', () {
    expect(s.actions, {'open': 1, 'in_progress': 0, 'submitted': 1, 'done': 1, 'overdue': 1});
  });

  test('survives a JSON round trip (server → app)', () {
    final again = ReportSummary.fromJson(s.toJson());
    expect(again.toJson(), s.toJson());
  });

  test('formatAnswer', () {
    AuditField f(String id) => fire.inputFields.firstWhere((r) => r.field.id == id).field;
    AuditField k(String id) => kitchen.inputFields.firstWhere((r) => r.field.id == id).field;
    expect(formatAnswer(f('exits_clear'), 'Yes'), 'Yes');
    expect(formatAnswer(f('last_service'), '2026-11-05'), '5 Nov 2026');
    expect(formatAnswer(k('chiller'), 4.0), '4 °C');
    expect(formatAnswer(k('pests'), ['Droppings', 'Gnaw marks']), 'Droppings, Gnaw marks');
    expect(
      formatAnswer(f('gps'), {'lat': 12.97, 'lng': 77.59, 'accuracy': 8}),
      '12.97, 77.59 (±8 m)',
    );
    expect(formatAnswer(f('signature'), 'att-1'), 'Signed');
    expect(formatAnswer(f('exits_clear'), null), '—');
  });
}
