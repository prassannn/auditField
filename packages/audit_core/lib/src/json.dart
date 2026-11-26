/// Small helpers for reading JSON *defensively*.
///
/// Form definitions arrive from the network, from old app versions and from
/// the form builder. Instead of crashing on a wrong type (`as String` throws),
/// we read what is usable and ignore the rest — the same approach auditForm
/// takes with its `normalize*` functions.
library;

String? readString(Object? value) => value is String ? value : null;

/// A finite number, or null. JSON numbers may decode as `int` or `double`.
double? readNum(Object? value) => value is num && value.isFinite ? value.toDouble() : null;

/// Only the literal `true` counts. The *string* "true" or the number 1 must
/// not, for example, fail a whole audit by accident.
bool readTrue(Object? value) => value == true;

/// A list of JSON objects; anything that isn't an object is skipped.
List<Map<String, Object?>> readObjects(Object? value) => value is List
    ? [
        for (final item in value)
          if (item is Map) Map<String, Object?>.from(item),
      ]
    : const [];

List<String> readStrings(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];
