import 'package:dart_frog/dart_frog.dart';

/// Converts database values into JSON-friendly ones: `DateTime` becomes an
/// ISO-8601 UTC string, e.g. "2026-11-25T10:00:00.000Z".
Object? toJsonSafe(Object? value) => switch (value) {
  DateTime d => d.toUtc().toIso8601String(),
  Map<Object?, Object?> m => {
    for (final e in m.entries) '${e.key}': toJsonSafe(e.value),
  },
  List<Object?> l => [for (final v in l) toJsonSafe(v)],
  _ => value,
};

Response ok(Object? body, {int status = 200}) =>
    Response.json(statusCode: status, body: toJsonSafe(body));

Response created(Object? body) => ok(body, status: 201);

Response noContent() => Response(statusCode: 204);
