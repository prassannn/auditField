import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

/// An error the client is meant to see, sent as
/// `{"error": {"code": "...", "message": "...", "details": ...}}`.
///
/// `code` is stable (the app can switch on it); `message` is for humans.
class ApiError implements Exception {
  const ApiError(this.status, this.code, this.message, {this.details});

  const ApiError.badRequest(String message, {Object? details})
    : this(HttpStatus.badRequest, 'bad_request', message, details: details);
  const ApiError.unauthorized([String message = 'Please sign in again.'])
    : this(HttpStatus.unauthorized, 'unauthorized', message);
  const ApiError.forbidden([
    String message = "You don't have permission to do that.",
  ]) : this(HttpStatus.forbidden, 'forbidden', message);
  const ApiError.notFound([String message = 'Not found.'])
    : this(HttpStatus.notFound, 'not_found', message);
  const ApiError.conflict(String code, String message, {Object? details})
    : this(HttpStatus.conflict, code, message, details: details);
  const ApiError.validation(String message, {Object? details})
    : this(
        HttpStatus.unprocessableEntity,
        'validation_failed',
        message,
        details: details,
      );
  const ApiError.methodNotAllowed()
    : this(
        HttpStatus.methodNotAllowed,
        'method_not_allowed',
        'Method not allowed.',
      );

  final int status;
  final String code;
  final String message;
  final Object? details;

  Response toResponse() => Response.json(
    statusCode: status,
    body: {
      'error': {'code': code, 'message': message, 'details': ?details},
    },
  );

  @override
  String toString() => 'ApiError($status $code: $message)';
}
