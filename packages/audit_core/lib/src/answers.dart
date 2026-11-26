/// Answers and the low-level rules for comparing them.
library;

/// All answers of one audit, keyed by field id.
///
/// Values are plain JSON: a `String` (text, the chosen option's label),
/// a `num` (number, rating, temperature), a `bool`, a `List` (multi-select)
/// or a `Map`. Plain JSON is what gets stored and sent over the network.
typedef Answers = Map<String, Object?>;

/// Whether a value counts as "answered".
///
/// Uses Dart 3 *pattern matching*: `String s` matches only strings and
/// gives us a typed variable `s` in that branch.
bool isAnswered(Object? value) => switch (value) {
  null => false,
  String s => s.trim().isNotEmpty,
  List<Object?> l => l.isNotEmpty,
  Map<Object?, Object?> m => m.isNotEmpty,
  _ => true,
};

/// Text form of a value, matching JavaScript's `String(value)`, so a whole
/// number prints as `5`, not Dart's `5.0`. This keeps results identical to
/// auditForm and between the app and the server.
String jsString(Object? value) {
  if (value is double &&
      value.isFinite &&
      value == value.truncateToDouble() &&
      value.abs() < 1e15) {
    return value.toInt().toString();
  }
  return '$value';
}

/// Loose, case-insensitive equality used by conditions and choice lookups.
///
/// Choice questions store the option *label* as text, but ratings store
/// numbers and checkboxes store booleans, while a condition's value is always
/// text. Comparing the text forms makes `5 == "5"` and `true == "yes"` work.
bool looseEquals(Object? value, String expected) {
  if (value == null) return false;
  final want = expected.trim().toLowerCase();
  if (value is List) {
    return value.any((v) => jsString(v).trim().toLowerCase() == want);
  }
  if (value is bool) {
    return '$value' == want ||
        (value && (want == 'yes' || want == 'checked')) ||
        (!value && (want == 'no' || want == 'unchecked'));
  }
  return jsString(value).trim().toLowerCase() == want;
}

/// A finite number from a number or numeric text; otherwise null.
double? toNumber(Object? value) {
  if (value is num) return value.isFinite ? value.toDouble() : null;
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final parsed = double.tryParse(trimmed);
  return parsed != null && parsed.isFinite ? parsed : null;
}

/// Rounds to 2 decimals the way JavaScript's `Math.round(n * 100) / 100`
/// does (halves round up, towards +∞), so scores match auditForm exactly.
/// Dart's own `round()` rounds halves away from zero, which differs for
/// negative numbers.
double round2(double n) => (n * 100 + 0.5).floorToDouble() / 100;
