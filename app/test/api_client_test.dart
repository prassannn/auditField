import 'package:flutter_test/flutter_test.dart';

import 'package:fieldaudit/core/api/api_client.dart';
import 'package:fieldaudit/core/api/api_exception.dart';
import 'package:fieldaudit/core/storage/key_value_store.dart';
import 'package:fieldaudit/features/auth/data/token_store.dart';

import 'support/fake_server.dart';

void main() {
  late FakeServer server;
  late TokenStore tokens;
  var expired = 0;

  ApiClient client() => ApiClient(
    baseUrl: 'http://fake',
    tokens: tokens,
    adapter: server,
    onSessionExpired: () => expired++,
  );

  setUp(() async {
    server = FakeServer();
    tokens = TokenStore(MemoryKeyValueStore());
    await tokens.saveTokens(access: 'old-access', refresh: 'refresh-1');
    await tokens.saveOrgId('org1');
    expired = 0;
  });

  test('sends the token and the org on every request', () async {
    server.on('GET /v1/sites', (r) {
      expect(r.headers['Authorization'], 'Bearer old-access');
      expect(r.headers['X-Org-Id'], 'org1');
      return (200, <Object>[]);
    });
    await client().get<List<dynamic>>('/v1/sites');
  });

  test('expired access token: refreshes once, retries, and saves new tokens', () async {
    server
      ..on(
        'GET /v1/sites',
        (r) => r.headers['Authorization'] == 'Bearer new-access'
            ? (200, ['ok'])
            : (
                401,
                {
                  'error': {'code': 'unauthorized', 'message': 'expired'},
                },
              ),
      )
      ..on(
        'POST /v1/auth/refresh',
        (_) => (200, {'accessToken': 'new-access', 'refreshToken': 'refresh-2'}),
      );
    expect(await client().get<List<dynamic>>('/v1/sites'), ['ok']);
    expect(server.calls, ['GET /v1/sites', 'POST /v1/auth/refresh', 'GET /v1/sites']);
    expect(await tokens.refreshToken(), 'refresh-2', reason: 'rotated');
  });

  test('the start-up profile call (/v1/auth/me) refreshes too', () async {
    server
      ..on(
        'GET /v1/auth/me',
        (r) => r.headers['Authorization'] == 'Bearer new-access'
            ? (200, {'id': 'u1'})
            : (
                401,
                {
                  'error': {'code': 'unauthorized', 'message': 'expired'},
                },
              ),
      )
      ..on(
        'POST /v1/auth/refresh',
        (_) => (200, {'accessToken': 'new-access', 'refreshToken': 'refresh-2'}),
      );
    expect(await client().get<Map<String, dynamic>>('/v1/auth/me'), {'id': 'u1'});
    expect(expired, 0);
  });

  test('a wrong password does NOT trigger a refresh', () async {
    server.on(
      'POST /v1/auth/login',
      (_) => (
        401,
        {
          'error': {'code': 'invalid_credentials', 'message': 'no'},
        },
      ),
    );
    await expectLater(client().post<void>('/v1/auth/login', {}), throwsA(isA<ApiException>()));
    expect(server.calls, ['POST /v1/auth/login']);
  });

  test('refresh rejected: the session ends', () async {
    server
      ..on(
        'GET /v1/sites',
        (_) => (
          401,
          {
            'error': {'code': 'unauthorized', 'message': 'expired'},
          },
        ),
      )
      ..on(
        'POST /v1/auth/refresh',
        (_) => (
          401,
          {
            'error': {'code': 'unauthorized', 'message': 'gone'},
          },
        ),
      );
    await expectLater(
      client().get<List<dynamic>>('/v1/sites'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(expired, 1);
  });

  test('no connection → ApiException.isNetwork', () async {
    server.offline = true;
    await expectLater(
      client().get<List<dynamic>>('/v1/sites'),
      throwsA(isA<ApiException>().having((e) => e.isNetwork, 'isNetwork', isTrue)),
    );
  });
}
