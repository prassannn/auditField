import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Base URL of a running server, e.g. http://127.0.0.1:8095 (set by tool/e2e.sh).
final e2eBaseUrl = Platform.environment['E2E_BASE_URL'];
final e2eSkip = e2eBaseUrl == null ? 'Set E2E_BASE_URL, or run tool/e2e.sh' : null;

/// A tiny HTTP client that remembers the access token and current org.
class ApiClient {
  String? accessToken;
  String? orgId;

  Future<(int, dynamic)> send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    final request = http.Request(method, Uri.parse('$e2eBaseUrl$path'))
      ..headers.addAll({
        'content-type': 'application/json',
        if (accessToken != null) 'authorization': 'Bearer $accessToken',
        'x-org-id': ?orgId,
        ...?headers,
      });
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await request.send());
    return (response.statusCode, response.body.isEmpty ? null : jsonDecode(response.body));
  }

  Future<(int, dynamic)> get(String path) => send('GET', path);
  Future<(int, dynamic)> post(String path, Object body) => send('POST', path, body: body);

  /// Registers a unique user and keeps their access token.
  Future<Map<String, dynamic>> register(String name) async {
    final email = '${name.toLowerCase()}.${DateTime.now().microsecondsSinceEpoch}@e2e.test';
    final (status, body) = await post('/v1/auth/register', {
      'email': email,
      'password': 'secret123',
      'name': name,
    });
    if (status != 201) throw StateError('register failed: $status $body');
    accessToken = (body as Map<String, dynamic>)['accessToken'] as String;
    return body;
  }
}
