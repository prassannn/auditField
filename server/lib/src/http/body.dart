import 'dart:convert';

import 'package:dart_frog/dart_frog.dart';

import 'api_error.dart';

const maxJsonBytes = 1024 * 1024;

/// The request body as a JSON object, or a 400 error.
Future<Map<String, Object?>> readJsonObject(RequestContext context) async {
  // Refuse huge bodies BEFORE reading them (a checklist is far below 1 MB).
  final length = int.tryParse(context.request.headers['content-length'] ?? '');
  if (length != null && length > maxJsonBytes) {
    throw const ApiError(413, 'too_large', 'The request is too large.');
  }
  final text = await context.request.body();
  if (text.length > maxJsonBytes) {
    throw const ApiError(413, 'too_large', 'The request is too large.');
  }
  try {
    final decoded = jsonDecode(text.isEmpty ? '{}' : text);
    if (decoded is Map<String, dynamic>) return decoded;
  } on FormatException {
    // fall through
  }
  throw const ApiError.badRequest('The request body must be a JSON object.');
}

/// A required, non-empty text field (trimmed).
String requireString(
  Map<String, Object?> body,
  String key, {
  int maxLength = 500,
}) {
  final value = body[key];
  if (value is! String || value.trim().isEmpty) {
    throw ApiError.badRequest('"$key" is required.');
  }
  if (value.length > maxLength) {
    throw ApiError.badRequest(
      '"$key" is too long (max $maxLength characters).',
    );
  }
  return value.trim();
}

/// An optional text field; null when absent or blank.
String? optionalString(
  Map<String, Object?> body,
  String key, {
  int maxLength = 2000,
}) {
  final value = body[key];
  if (value == null) return null;
  if (value is! String) throw ApiError.badRequest('"$key" must be text.');
  if (value.length > maxLength) {
    throw ApiError.badRequest(
      '"$key" is too long (max $maxLength characters).',
    );
  }
  return value.trim().isEmpty ? null : value.trim();
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

/// Rejects ids that aren't UUIDs before they reach the database.
String requireUuid(String? value, String what) {
  final v = value?.toLowerCase();
  if (v == null || !_uuid.hasMatch(v)) throw ApiError.badRequest('Invalid $what id.');
  return v;
}

bool isUuid(String? value) => value != null && _uuid.hasMatch(value.toLowerCase());
