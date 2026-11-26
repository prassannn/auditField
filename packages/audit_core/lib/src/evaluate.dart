/// One call that produces everything shown on an audit's result:
/// score, auto-failures and grade. Used live in the app AND by the server
/// on submit, so both always agree.
library;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'auto_fail.dart';
import 'grade.dart';
import 'models.dart';
import 'scoring.dart';

@immutable
class AuditResult {
  const AuditResult({required this.score, required this.autoFailures, required this.grade});

  /// Null when the form has scoring switched off.
  final ScoreResult? score;
  final List<AutoFailure> autoFailures;
  final GradeBand? grade;

  bool get autoFailed => autoFailures.isNotEmpty;
  double? get scorePercent => score?.scorePercent;
}

AuditResult evaluateAudit(FormDefinition definition, Answers answers) {
  final score = scoreAudit(definition, answers);
  final failures = autoFailures(definition, answers);
  return AuditResult(
    score: score,
    autoFailures: failures,
    grade: resolveGrade(definition, score?.scorePercent, autoFailed: failures.isNotEmpty),
  );
}
