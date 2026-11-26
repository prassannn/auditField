import 'package:postgres/postgres.dart';

import '../config.dart';

/// A thin wrapper around the `postgres` package.
///
/// Queries use NAMED parameters (`@email`), never string concatenation,
/// so user input can't change the SQL (that's how SQL injection happens).
class Db {
  Db._(this._session, this._pool);

  /// Opens a connection pool (up to 10 connections shared by all requests).
  factory Db.open(Config config) {
    final pool = Pool<void>.withEndpoints(
      [
        Endpoint(
          host: config.dbHost,
          port: config.dbPort,
          database: config.dbName,
          username: config.dbUser,
          password: config.dbPassword,
        ),
      ],
      settings: const PoolSettings(
        maxConnectionCount: 10,
        sslMode: SslMode.disable,
      ),
    );
    return Db._(pool, pool);
  }

  final Session _session;

  /// Null while inside a transaction.
  final Pool<void>? _pool;

  /// Rows as `{column: value}` maps.
  Future<List<Map<String, dynamic>>> query(
    String sql, [
    Map<String, Object?> params = const {},
  ]) async {
    final result = await _session.execute(Sql.named(sql), parameters: params);
    return [for (final row in result) row.toColumnMap()];
  }

  Future<Map<String, dynamic>?> queryOne(
    String sql, [
    Map<String, Object?> params = const {},
  ]) async {
    final rows = await query(sql, params);
    return rows.isEmpty ? null : rows.first;
  }

  /// Runs several statements as ONE unit: all succeed, or none are saved.
  Future<T> transaction<T>(Future<T> Function(Db tx) action) {
    final pool = _pool;
    if (pool == null) return action(this); // already inside a transaction
    return pool.runTx((session) => action(Db._(session, null)));
  }

  /// Runs a multi-statement SQL script (used for migrations).
  Future<void> runScript(String sql) => _session.execute(sql, queryMode: QueryMode.simple);

  Future<void> close() async => _pool?.close();
}
