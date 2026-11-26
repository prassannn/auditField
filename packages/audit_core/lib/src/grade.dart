/// Turning a percentage into a verdict. Port of auditForm `lib/audits/grade.ts`.
library;

import 'package:meta/meta.dart';

import 'models.dart';

/// The band containing [scorePercent]. Bands are checked in order, so at a
/// shared boundary (75 is in both 75–90 and 50–75) the earlier one wins.
GradeBand? gradeFor(FormDefinition definition, double? scorePercent) {
  if (scorePercent == null || !scorePercent.isFinite) return null;
  for (final b in definition.gradeBands) {
    if (scorePercent >= b.min && scorePercent <= b.max) return b;
  }
  return null;
}

/// The lowest band, the verdict for an auto-failed audit.
GradeBand? worstBand(FormDefinition definition) {
  if (definition.gradeBands.isEmpty) return null;
  return definition.gradeBands.reduce((worst, b) => b.min < worst.min ? b : worst);
}

/// An auto-failed audit gets the worst band, whatever its score.
GradeBand? resolveGrade(
  FormDefinition definition,
  double? scorePercent, {
  bool autoFailed = false,
}) => autoFailed ? worstBand(definition) : gradeFor(definition, scorePercent);

/// Problems the form builder should warn about.
@immutable
class GradeBandProblems {
  const GradeBandProblems({required this.gaps, required this.overlaps, required this.inverted});

  /// Score ranges no band covers, e.g. `(80, 90)`.
  final List<(double, double)> gaps;

  /// Pairs of band ids that overlap (a shared edge is fine).
  final List<(String, String)> overlaps;

  /// Band ids whose min is above their max.
  final List<String> inverted;

  bool get isEmpty => gaps.isEmpty && overlaps.isEmpty && inverted.isEmpty;
}

GradeBandProblems validateGradeBands(List<GradeBand> bands) {
  final inverted = [
    for (final b in bands)
      if (b.min > b.max) b.id,
  ];
  final overlaps = <(String, String)>[];
  for (var i = 0; i < bands.length; i++) {
    for (var j = i + 1; j < bands.length; j++) {
      final a = bands[i];
      final b = bands[j];
      if (a.min > a.max || b.min > b.max) continue;
      if (a.min < b.max && b.min < a.max) overlaps.add((a.id, b.id));
    }
  }
  // Sweep from 0 to 100; anything the bands don't reach is a gap.
  final gaps = <(double, double)>[];
  final sane = bands.where((b) => b.min <= b.max).toList()..sort((a, b) => a.min.compareTo(b.min));
  var cursor = 0.0;
  for (final band in sane) {
    if (band.min > cursor) gaps.add((cursor, band.min));
    if (band.max > cursor) cursor = band.max;
    if (cursor >= 100) break;
  }
  if (cursor < 100) gaps.add((cursor, 100));
  return GradeBandProblems(gaps: gaps, overlaps: overlaps, inverted: inverted);
}
