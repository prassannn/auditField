import 'dart:io';

/// All server settings, read from environment variables.
///
/// Development needs no setup: every value has a local default that matches
/// docker-compose.yml. In production (`APP_ENV=production`) the secret MUST
/// be set, so a forgotten variable can't silently use the dev secret.
class Config {
  Config({
    required this.isProduction,
    required this.dbHost,
    required this.dbPort,
    required this.dbName,
    required this.dbUser,
    required this.dbPassword,
    required this.jwtSecret,
    required this.storageDir,
    required this.allowedOrigins,
    this.accessTokenTtl = const Duration(minutes: 15),
    this.refreshTokenTtl = const Duration(days: 30),
    this.bcryptRounds = 10,
    this.trustProxy = false,
  });

  factory Config.fromEnvironment([Map<String, String>? environment]) {
    final env = environment ?? Platform.environment;
    final isProduction = env['APP_ENV'] == 'production';
    final secret = env['JWT_SECRET'] ?? '';
    if (isProduction && secret.length < 32) {
      throw StateError(
        'JWT_SECRET must be set (32+ characters) in production.',
      );
    }
    return Config(
      isProduction: isProduction,
      dbHost: env['DB_HOST'] ?? '127.0.0.1',
      dbPort: int.tryParse(env['DB_PORT'] ?? '') ?? 5440,
      dbName: env['DB_NAME'] ?? 'fieldaudit',
      dbUser: env['DB_USER'] ?? 'fieldaudit',
      dbPassword: env['DB_PASSWORD'] ?? 'fieldaudit_dev',
      jwtSecret: secret.isNotEmpty ? secret : 'dev-only-secret-not-for-production!!',
      storageDir: env['STORAGE_DIR'] ?? 'storage',
      allowedOrigins: (env['CORS_ORIGINS'] ?? '')
          .split(',')
          .map((o) => o.trim())
          .where((o) => o.isNotEmpty)
          .toList(),
      bcryptRounds: int.tryParse(env['BCRYPT_ROUNDS'] ?? '') ?? 10,
      trustProxy: env['TRUST_PROXY'] == 'true',
    );
  }

  final bool isProduction;
  final String dbHost;
  final int dbPort;
  final String dbName;
  final String dbUser;
  final String dbPassword;

  /// Signs access tokens. Anyone with it could forge a login, keep it secret.
  final String jwtSecret;

  /// Where uploaded photos are saved.
  final String storageDir;

  /// Browser origins allowed to call the API (CORS). In development, any
  /// `http://localhost:<port>` is also allowed (for `flutter run -d chrome`).
  final List<String> allowedOrigins;
  final Duration accessTokenTtl;
  final Duration refreshTokenTtl;

  /// bcrypt cost: each +1 doubles the time to hash (and to brute-force).
  final int bcryptRounds;

  /// Behind a reverse proxy (Caddy/nginx), the real client IP is in the
  /// X-Forwarded-For header. Only trust it when a proxy really sets it.
  final bool trustProxy;

  bool isOriginAllowed(String origin) {
    if (allowedOrigins.contains(origin)) return true;
    if (isProduction) return false;
    final uri = Uri.tryParse(origin);
    return uri != null &&
        uri.scheme == 'http' &&
        (uri.host == 'localhost' || uri.host == '127.0.0.1');
  }
}
