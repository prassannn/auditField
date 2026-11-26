/// FieldAudit's shared rules: the form model, show-if conditions, scoring,
/// grades, auto-fail and submit validation.
///
/// Pure Dart (no Flutter, no database, no network), so the SAME code runs in
/// the Flutter app and on the Dart Frog server, and is fast to unit-test.
library;

export 'src/answer_text.dart';
export 'src/answers.dart';
export 'src/auto_fail.dart';
export 'src/conditions.dart';
export 'src/definition_check.dart';
export 'src/evaluate.dart';
export 'src/field_defaults.dart';
export 'src/grade.dart';
export 'src/models.dart';
export 'src/reports.dart';
export 'src/samples.dart';
export 'src/scoring.dart';
export 'src/validation.dart';
export 'src/visibility.dart';
