import 'package:dio/dio.dart';

/// An API failure the UI can show. `code` matches the server's error codes
/// (e.g. `invalid_credentials`), or `network` when the server can't be reached.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final error = data['error'] as Map;
      return ApiException(
        statusCode: e.response?.statusCode ?? 0,
        code: '${error['code']}',
        message: '${error['message']}',
        details: error['details'],
      );
    }
    if (e.response == null) {
      return const ApiException(
        statusCode: 0,
        code: 'network',
        message: "Can't reach the server. Check your connection.",
      );
    }
    return ApiException(
      statusCode: e.response!.statusCode ?? 0,
      code: 'http_${e.response!.statusCode}',
      message: 'The server answered with an error (${e.response!.statusCode}).',
    );
  }

  final int statusCode;
  final String code;
  final String message;
  final Object? details;

  /// No answer at all: offline, server down, timeout.
  bool get isNetwork => code == 'network';

  @override
  String toString() => 'ApiException($statusCode $code: $message)';
}
