/// Weighted scoring. Port of auditForm `lib/audits/scoring.ts`.
///
/// Rules:
/// - A question scores only if its options carry scores (yes/no, pass/fail,
///   compliance, weighted score…) or it's a temperature with a range.
/// - Hidden questions and "N/A" answers (an option with no score) are left
///   out of BOTH the points earned and the maximum, so N/A never lowers
///   the result. (The most common scoring bug in audit tools.)
/// - A visible scorable question left unanswered earns 0 of its maximum:
///   a half-filled audit must not score 100 %.
/// - Points × question weight × section weight (each default 1).
library;

import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'answers.dart';
import 'conditions.dart';
import 'models.dart';
import 'visibility.dart';

/// One visible question's contribution. `scored == false` means it takes no
/// part in scoring, and then `earned`/`maxScore` are null (not zero!).
@immutable
class FieldScore {
  const FieldScore({
    required this.fieldId,
    required this.sectionId,
    required this.weight,
    required this.earned,
    required this.maxScore,
  });

  final String fieldId;
  final String sectionId;
  final double weight;

  /// Already multiplied by [weight]; not rounded (rounding happens once,
  /// at the end, so many small parts still add up exactly).
  final double? earned;
  final double? maxScore;

  bool get scored => maxScore != null;
}

@immutable
class SectionScore {
  const SectionScore({
    required this.sectionId,
    required this.title,
    required this.score,
    required this.maxScore,
  });

  final String sectionId;
  final String title;
  final double score;
  final double maxScore;
}

@immutable
class ScoreResult {
  const ScoreResult({
    required this.score,
    required this.maxScore,
    required this.scorePercent,
    required this.bySection,
  });

  final double score;
  final double maxScore;

  /// 0–100 with 2 decimals; null when nothing scorable was answered/visible.
  final double? scorePercent;
  final List<SectionScore> bySection;
}

double _weightOf(double? fieldWeight, double? sectionWeight) {
  final f = fieldWeight != null && fieldWeight > 0 ? fieldWeight : 1.0;
  final s = sectionWeight != null && sectionWeight > 0 ? sectionWeight : 1.0;
  return f * s;
}

/// (earned, max) for one field, unweighted; null = not scored.
({double earned, double max})? _scoreField(AuditField field, Object? value) {
  if (field.type == FieldType.temperature) {
    if (field.min == null && field.max == null) return null;
    final ok = isInRange(field, value);
    if (ok == null) return (earned: 0, max: 1); // unanswered (or not a number)
    return (earned: ok ? 1 : 0, max: 1);
  }

  final scores = [
    for (final o in field.options)
      if (o.score != null) o.score!,
  ];
  if (scores.isEmpty) return null;

  if (field.type.isMultiChoice) {
    // Any combination can be chosen, so the maximum is every positive score.
    final max = scores.fold(0.0, (sum, s) => sum + math.max(s, 0));
    if (max <= 0) return null;
    if (!isAnswered(value)) return (earned: 0, max: max);
    final earned = field.options
        .where((o) => o.score != null && looseEquals(value, o.label))
        .fold(0.0, (sum, o) => sum + o.score!);
    return (earned: earned, max: max);
  }

  final max = scores.reduce(math.max);
  if (max <= 0) return null;
  if (!isAnswered(value)) return (earned: 0, max: max);
  final chosen = selectedOption(field, value);
  // Answered with an option that has no score (N/A): drop the whole field.
  if (chosen == null || chosen.score == null) return null;
  return (earned: chosen.score!, max: max);
}

/// Every VISIBLE question's contribution, in order. Empty when scoring is off.
List<FieldScore> fieldScores(FormDefinition definition, Answers answers) {
  if (!definition.scoringEnabled) return const [];
  final visible = visibleFieldIds(definition, answers);
  final out = <FieldScore>[];
  // Record destructuring: each item is (field: ..., section: ...).
  for (final (:field, :section) in definition.inputFields) {
    if (!visible.contains(field.id)) continue;
    final weight = _weightOf(field.weight, section.weight);
    final result = _scoreField(field, answers[field.id]);
    out.add(
      FieldScore(
        fieldId: field.id,
        sectionId: section.id,
        weight: weight,
        earned: result == null ? null : result.earned * weight,
        maxScore: result == null ? null : result.max * weight,
      ),
    );
  }
  return out;
}

/// The audit's score; null when the form has scoring switched off.
ScoreResult? scoreAudit(FormDefinition definition, Answers answers) {
  if (!definition.scoringEnabled) return null;
  final titles = {for (final s in definition.sections) s.id: s.title};
  final sections = <String, ({double score, double max})>{};
  var score = 0.0;
  var maxScore = 0.0;
  for (final row in fieldScores(definition, answers)) {
    if (!row.scored) continue;
    score += row.earned!;
    maxScore += row.maxScore!;
    final bucket = sections[row.sectionId] ?? (score: 0.0, max: 0.0);
    sections[row.sectionId] = (score: bucket.score + row.earned!, max: bucket.max + row.maxScore!);
  }
  return ScoreResult(
    score: round2(score),
    maxScore: round2(maxScore),
    scorePercent: maxScore > 0 ? round2(score / maxScore * 100) : null,
    bySection: [
      for (final MapEntry(key: id, value: s) in sections.entries)
        SectionScore(
          sectionId: id,
          title: (titles[id] ?? '').isEmpty ? 'Untitled section' : titles[id]!,
          score: round2(s.score),
          maxScore: round2(s.max),
        ),
    ],
  );
}
