import 'package:server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

void main() {
  late Db db;
  late AuthService auth;

  setUpAll(() async => db = await openFreshTestDb());
  tearDownAll(() => db.close());
  setUp(() async {
    await clearData(db);
    auth = AuthService(db, testConfig);
  });

  Matcher apiError(int status, [String? code]) => isA<ApiError>()
      .having((e) => e.status, 'status', status)
      .having((e) => e.code, 'code', code ?? anything);

  test('register returns tokens; the access token identifies the user', () async {
    final s = await auth.register(email: ' Asha@Example.com ', password: 'secret123', name: 'Asha');
    final user = s['user']! as Map;
    expect(user['email'], 'asha@example.com', reason: 'emails are stored lower-case');
    expect(auth.tokens.verifyAccessToken(s['accessToken']! as String), user['id']);
    expect(auth.tokens.verifyAccessToken('${s['accessToken']}x'), isNull, reason: 'tampered');
    final row = await db.queryOne('SELECT password_hash FROM users');
    expect(row!['password_hash'], startsWith(r'$2a$'), reason: 'never stored in plain text');
  });

  test('register rejects duplicates (any case), bad emails and short passwords', () async {
    await auth.register(email: 'a@b.co', password: 'secret123', name: 'A');
    await expectLater(
      auth.register(email: 'A@B.CO', password: 'secret123', name: 'A2'),
      throwsA(apiError(409, 'email_taken')),
    );
    await expectLater(
      auth.register(email: 'nope', password: 'secret123', name: 'X'),
      throwsA(apiError(400)),
    );
    await expectLater(
      auth.register(email: 'x@y.co', password: 'short', name: 'X'),
      throwsA(apiError(400)),
    );
  });

  test('login: right password works; wrong password and unknown email look identical', () async {
    await auth.register(email: 'a@b.co', password: 'secret123', name: 'A');
    expect(
      (await auth.login(email: 'A@b.co', password: 'secret123'))['accessToken'],
      isA<String>(),
    );
    await expectLater(
      auth.login(email: 'a@b.co', password: 'wrong-password'),
      throwsA(apiError(401, 'invalid_credentials')),
    );
    await expectLater(
      auth.login(email: 'ghost@b.co', password: 'secret123'),
      throwsA(apiError(401, 'invalid_credentials')),
    );
  });

  test('refresh rotates the token; reusing an old one ends every session', () async {
    final first = await auth.register(email: 'a@b.co', password: 'secret123', name: 'A');
    final second = await auth.refresh(first['refreshToken']! as String);
    expect(second['refreshToken'], isNot(first['refreshToken']));

    // Someone replays the OLD token (e.g. it was stolen)…
    await expectLater(auth.refresh(first['refreshToken']! as String), throwsA(apiError(401)));
    // …so even the newest token is now revoked.
    await expectLater(auth.refresh(second['refreshToken']! as String), throwsA(apiError(401)));
  });

  test('logout revokes the refresh token', () async {
    final s = await auth.register(email: 'a@b.co', password: 'secret123', name: 'A');
    await auth.logout(s['refreshToken']! as String);
    await expectLater(auth.refresh(s['refreshToken']! as String), throwsA(apiError(401)));
  });
}
