import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import '../config.dart';

/// Two kinds of token:
/// - ACCESS token: a signed JWT, valid 15 minutes, sent with every request.
///   The server checks the signature; no database lookup needed.
/// - REFRESH token: a long random string, valid 30 days, used only to get a
///   new access token. Stored HASHED in the database so it can be revoked
///   (log out, stolen phone) and rotated on every use.
class Tokens {
  Tokens(this._config);

  final Config _config;
  static final _random = Random.secure();

  String issueAccessToken(String userId) => JWT({'sub': userId}).sign(
    SecretKey(_config.jwtSecret),
    expiresIn: _config.accessTokenTtl,
  );

  /// The user id inside a valid, unexpired token; otherwise null.
  String? verifyAccessToken(String token) {
    try {
      final jwt = JWT.verify(token, SecretKey(_config.jwtSecret));
      final sub = (jwt.payload as Map)['sub'];
      return sub is String ? sub : null;
    } on JWTException {
      return null;
    }
  }

  static String newRefreshToken() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static String hash(String token) => sha256.convert(utf8.encode(token)).toString();
}
