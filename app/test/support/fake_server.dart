import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef FakeHandler = (int, Object?) Function(RequestOptions request);

/// Stands in for the real server: answers requests from a table of
/// handlers keyed like 'GET /v1/auth/me'. Records every request.
class FakeServer implements HttpClientAdapter {
  final handlers = <String, FakeHandler>{};
  final requests = <RequestOptions>[];

  /// When true, every request fails like a phone with no signal.
  bool offline = false;

  void on(String route, FakeHandler handler) => handlers[route] = handler;

  List<String> get calls => [for (final r in requests) '${r.method} ${r.path}'];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline (fake)');
    }
    final key = '${options.method} ${options.path}';
    final handler = handlers[key];
    final (status, body) = handler == null
        ? (
            404,
            {
              'error': {'code': 'not_found', 'message': 'No fake for $key'},
            },
          )
        : handler(options);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A typical signed-in user's /v1/auth/me answer.
Map<String, Object?> meJson({List<Map<String, Object?>>? orgs}) => {
  'id': 'u1',
  'email': 'asha@example.com',
  'name': 'Asha',
  'orgs':
      orgs ??
      [
        {'id': 'org1', 'name': 'Acme Foods', 'role': 'owner'},
      ],
};

const tokensJson = {'accessToken': 'access-1', 'refreshToken': 'refresh-1', 'expiresIn': 900};

const emptySync = {
  'serverTime': '2026-11-25T10:00:00.000Z',
  'sites': <Object>[],
  'forms': <Object>[],
};

/// A signed-in phone: tokens + saved profile (owner of "Acme Foods").
Map<String, String> signedInStorage({String role = 'owner'}) => {
  'auth.accessToken': 'access-1',
  'auth.refreshToken': 'refresh-1',
  'auth.orgId': 'org1',
  'auth.profile':
      '{"id":"u1","email":"asha@example.com","name":"Asha",'
      '"orgs":[{"id":"org1","name":"Acme Foods","role":"$role"}]}',
};
