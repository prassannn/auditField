import 'dart:io';

import '../config.dart';
import '../db/database.dart';
import '../http/api_error.dart';
import 'passwords.dart';
import 'tokens.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Register, log in, refresh and log out.
class AuthService {
  AuthService(this._db, this._config) : tokens = Tokens(_config);

  final Db _db;
  final Config _config;
  final Tokens tokens;

  Future<Map<String, Object?>> register({
    required String email,
    required String password,
    required String name,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (!_emailPattern.hasMatch(normalized)) {
      throw const ApiError.badRequest('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const ApiError.badRequest(
        'Password must be at least 8 characters.',
      );
    }
    final hash = await hashPassword(password, rounds: _config.bcryptRounds);
    final user = await _db.queryOne(
      '''INSERT INTO users (email, name, password_hash) VALUES (@email, @name, @hash)
         ON CONFLICT (email) DO NOTHING
         RETURNING id, email, name''',
      {'email': normalized, 'name': name.trim(), 'hash': hash},
    );
    if (user == null) {
      throw const ApiError.conflict(
        'email_taken',
        'An account with this email already exists.',
      );
    }
    return _session(user);
  }

  Future<Map<String, Object?>> login({
    required String email,
    required String password,
  }) async {
    final user = await _db.queryOne(
      'SELECT id, email, name, password_hash FROM users WHERE email = @email',
      {'email': email.trim().toLowerCase()},
    );
    // Same work and same message whether the email or the password is wrong.
    final hash = (user?['password_hash'] as String?) ?? await dummyHash(_config.bcryptRounds);
    final ok = await verifyPassword(password, hash);
    if (user == null || !ok) {
      throw const ApiError(
        HttpStatus.unauthorized,
        'invalid_credentials',
        'Email or password is incorrect.',
      );
    }
    return _session(user);
  }

  /// Swaps a refresh token for a new pair ("rotation"). Using an OLD,
  /// already-rotated token means it was probably stolen, so every session of
  /// that user is ended ("reuse detection").
  Future<Map<String, Object?>> refresh(String refreshToken) async {
    // The transaction returns null for "reuse detected" instead of throwing:
    // an exception inside a transaction ROLLS IT BACK, which would undo the
    // very revocation we need to keep. So: commit first, then report.
    final session = await _db.transaction((tx) async {
      final row = await tx.queryOne(
        '''
        SELECT t.id, t.user_id, t.expires_at, t.revoked_at, u.email, u.name
        FROM refresh_tokens t JOIN users u ON u.id = t.user_id
        WHERE t.token_hash = @hash FOR UPDATE OF t''',
        {'hash': Tokens.hash(refreshToken)},
      );
      if (row == null) throw const ApiError.unauthorized();
      if (row['revoked_at'] != null) {
        await tx.query(
          'UPDATE refresh_tokens SET revoked_at = now() WHERE user_id = @uid AND revoked_at IS NULL',
          {'uid': row['user_id']},
        );
        return null;
      }
      if ((row['expires_at'] as DateTime).isBefore(DateTime.now())) {
        throw const ApiError.unauthorized('Your session expired. Please sign in again.');
      }
      await tx.query(
        'UPDATE refresh_tokens SET revoked_at = now() WHERE id = @id',
        {'id': row['id']},
      );
      return _session({'id': row['user_id'], 'email': row['email'], 'name': row['name']}, db: tx);
    });
    return session ??
        (throw const ApiError.unauthorized('This session has ended. Please sign in again.'));
  }

  Future<void> logout(String refreshToken) => _db.query(
    'UPDATE refresh_tokens SET revoked_at = now() WHERE token_hash = @hash AND revoked_at IS NULL',
    {'hash': Tokens.hash(refreshToken)},
  );

  Future<Map<String, Object?>> _session(
    Map<String, dynamic> user, {
    Db? db,
  }) async {
    final refreshToken = Tokens.newRefreshToken();
    await (db ?? _db).query(
      'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES (@uid, @hash, @exp)',
      {
        'uid': user['id'],
        'hash': Tokens.hash(refreshToken),
        'exp': DateTime.now().add(_config.refreshTokenTtl).toUtc(),
      },
    );
    return {
      'accessToken': tokens.issueAccessToken(user['id'] as String),
      'refreshToken': refreshToken,
      'expiresIn': _config.accessTokenTtl.inSeconds,
      'user': {'id': user['id'], 'email': user['email'], 'name': user['name']},
    };
  }
}
