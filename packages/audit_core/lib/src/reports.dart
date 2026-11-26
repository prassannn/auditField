/// Dashboard numbers from a list of audits and actions. Used by the server
/// (online dashboard) AND by the app (offline, from its own database), so
/// both always show the same figures.
library;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'conditions.dart';
import 'models.dart';
import 'visibility.dart';

@immutable
class AuditRecord {
  const AuditRecord({
    required this.submittedAt,
    required this.definition,
    required this.answers,
    this.siteName,
    this.scorePercent,
    this.gradeLabel,
    this.autoFailed = false,
  });

  final DateTime submittedAt;
  final FormDefinition definition;
  final Answers answers;
  final String? siteName;
  final double? scorePercent;
  final String? gradeLabel;
  final bool autoFailed;
}

@immutable
class ActionRecord {
  const ActionRecord({required this.status, this.dueDate});

  final String status;

  /// 'yyyy-mm-dd'
  final String? dueDate;
}

typedef CountAndAverage = ({String label, int count, double? average});
typedef WeekBucket = ({DateTime weekStart, int count, double? average});
typedef FailingQuestion = ({String label, String formTitle, int failed, int answered});

@immutable
class ReportSummary {
  const ReportSummary({
    required this.audits,
    required this.averageScore,
    required this.autoFailed,
    required this.byGrade,
    required this.bySite,
    required this.weekly,
    required this.failingQuestions,
    required this.actions,
  });

  final int audits;
  final double? averageScore;
  final int autoFailed;

  /// Grade label → count, most common first.
  final List<({String label, int count})> byGrade;

  /// Sites, weakest average first.
  final List<CountAndAverage> bySite;

  /// One bucket per week (Monday start), oldest first, gaps included.
  final List<WeekBucket> weekly;

  /// Questions failed most often.
  final List<FailingQuestion> failingQuestions;

  /// open / in_progress / submitted / done / overdue counts.
  final Map<String, int> actions;

  Map<String, Object?> toJson() => {
    'audits': audits,
    'averageScore': averageScore,
    'autoFailed': autoFailed,
    'byGrade': [
      for (final g in byGrade) {'label': g.label, 'count': g.count},
    ],
    'bySite': [
      for (final s in bySite) {'label': s.label, 'count': s.count, 'average': s.average},
    ],
    'weekly': [
      for (final w in weekly)
        {'weekStart': w.weekStart.toIso8601String(), 'count': w.count, 'average': w.average},
    ],
    'failingQuestions': [
      for (final q in failingQuestions)
        {'label': q.label, 'formTitle': q.formTitle, 'failed': q.failed, 'answered': q.answered},
    ],
    'actions': actions,
  };

  factory ReportSummary.fromJson(Map<String, Object?> json) {
    List<Map<String, Object?>> list(String key) => [
      for (final e in (json[key] as List? ?? const [])) Map<String, Object?>.from(e as Map),
    ];
    double? number(Object? v) => (v as num?)?.toDouble();
    return ReportSummary(
      audits: json['audits']! as int,
      averageScore: number(json['averageScore']),
      autoFailed: json['autoFailed']! as int,
      byGrade: [
        for (final g in list('byGrade')) (label: g['label']! as String, count: g['count']! as int),
      ],
      bySite: [
        for (final s in list('bySite'))
          (label: s['label']! as String, count: s['count']! as int, average: number(s['average'])),
      ],
      weekly: [
        for (final w in list('weekly'))
          (
            weekStart: DateTime.parse(w['weekStart']! as String),
            count: w['count']! as int,
            average: number(w['average']),
          ),
      ],
      failingQuestions: [
        for (final q in list('failingQuestions'))
          (
            label: q['label']! as String,
            formTitle: q['formTitle']! as String,
            failed: q['failed']! as int,
            answered: q['answered']! as int,
          ),
      ],
      actions: {
        for (final e in (json['actions'] as Map? ?? const {}).entries) '${e.key}': e.value as int,
      },
    );
  }
}

double? _average(Iterable<double?> values) {
  final real = values.whereType<double>().toList();
  if (real.isEmpty) return null;
  return round2(real.reduce((a, b) => a + b) / real.length);
}

DateTime _monday(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

ReportSummary summarize({
  required List<AuditRecord> audits,
  required List<ActionRecord> actions,
  required DateTime from,
  required DateTime to,
  DateTime? today,
  int topQuestions = 5,
}) {
  final inRange = audits
      .where((a) => !a.submittedAt.isBefore(from) && a.submittedAt.isBefore(to))
      .toList();

  final grades = <String, int>{};
  for (final a in inRange) {
    final g = a.gradeLabel;
    if (g != null) grades[g] = (grades[g] ?? 0) + 1;
  }

  final sites = <String, List<double?>>{};
  for (final a in inRange) {
    (sites[a.siteName ?? 'No site'] ??= []).add(a.scorePercent);
  }
  final bySite = [
    for (final e in sites.entries)
      (label: e.key, count: e.value.length, average: _average(e.value)),
  ]..sort((a, b) => (a.average ?? 101).compareTo(b.average ?? 101));

  final weeks = <DateTime, List<double?>>{};
  for (var w = _monday(from); w.isBefore(to); w = DateTime(w.year, w.month, w.day + 7)) {
    weeks[w] = [];
  }
  for (final a in inRange) {
    weeks[_monday(a.submittedAt.toLocal())]?.add(a.scorePercent);
  }

  // Which questions fail most? Only VISIBLE questions count as asked.
  final failing = <String, ({String label, String formTitle, int failed, int answered})>{};
  for (final a in inRange) {
    final visible = visibleFieldIds(a.definition, a.answers);
    for (final ref in a.definition.inputFields) {
      final f = ref.field;
      if (!visible.contains(f.id) || !isAnswered(a.answers[f.id])) continue;
      final outcome = answerOutcome(f, a.answers[f.id]);
      if (outcome == null) continue;
      final key = '${a.definition.title}::${f.label}';
      final prev =
          failing[key] ?? (label: f.label, formTitle: a.definition.title, failed: 0, answered: 0);
      failing[key] = (
        label: prev.label,
        formTitle: prev.formTitle,
        failed: prev.failed + (outcome == Outcome.fail ? 1 : 0),
        answered: prev.answered + 1,
      );
    }
  }
  final failingQuestions = failing.values.where((q) => q.failed > 0).toList()
    ..sort(
      (a, b) => b.failed != a.failed ? b.failed.compareTo(a.failed) : a.label.compareTo(b.label),
    );

  final now = today ?? DateTime.now();
  final todayDate = DateTime(now.year, now.month, now.day);
  final actionCounts = {'open': 0, 'in_progress': 0, 'submitted': 0, 'done': 0, 'overdue': 0};
  for (final a in actions) {
    actionCounts[a.status] = (actionCounts[a.status] ?? 0) + 1;
    final due = a.dueDate == null ? null : DateTime.tryParse(a.dueDate!);
    if (due != null && a.status != 'done' && due.isBefore(todayDate)) {
      actionCounts['overdue'] = actionCounts['overdue']! + 1;
    }
  }

  return ReportSummary(
    audits: inRange.length,
    averageScore: _average(inRange.map((a) => a.scorePercent)),
    autoFailed: inRange.where((a) => a.autoFailed).length,
    byGrade: [for (final e in grades.entries) (label: e.key, count: e.value)]
      ..sort((a, b) => b.count.compareTo(a.count)),
    bySite: bySite,
    weekly: [
      for (final e in weeks.entries)
        (weekStart: e.key, count: e.value.length, average: _average(e.value)),
    ],
    failingQuestions: failingQuestions.take(topQuestions).toList(),
    actions: actionCounts,
  );
}
