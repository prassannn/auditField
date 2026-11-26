import 'dart:convert';

import '../../../core/storage/key_value_store.dart';

/// Keeps the login tokens, the chosen organization and the last known
/// profile (so the app can open OFFLINE, with no server to ask).
/// Values are cached in memory so each request doesn't hit storage.
class TokenStore {
  TokenStore(this._store);

  final KeyValueStore _store;
  bool _loaded = false;
  String? _access;
  String? _refresh;
  String? _orgId;

  static const _kAccess = 'auth.accessToken';
  static const _kRefresh = 'auth.refreshToken';
  static const _kOrg = 'auth.orgId';
  static const _kProfile = 'auth.profile';

  Future<void> _load() async {
    if (_loaded) return;
    _access = await _store.read(_kAccess);
    _refresh = await _store.read(_kRefresh);
    _orgId = await _store.read(_kOrg);
    _loaded = true;
  }

  Future<String?> accessToken() async {
    await _load();
    return _access;
  }

  Future<String?> refreshToken() async {
    await _load();
    return _refresh;
  }

  Future<String?> orgId() async {
    await _load();
    return _orgId;
  }

  Future<void> saveTokens({required String access, required String refresh}) async {
    _access = access;
    _refresh = refresh;
    _loaded = true;
    await _store.write(_kAccess, access);
    await _store.write(_kRefresh, refresh);
  }

  Future<void> saveOrgId(String? orgId) async {
    _orgId = orgId;
    await _store.write(_kOrg, orgId);
  }

  Future<Map<String, Object?>?> profile() async {
    final text = await _store.read(_kProfile);
    return text == null ? null : jsonDecode(text) as Map<String, Object?>;
  }

  Future<void> saveProfile(Map<String, Object?> profile) =>
      _store.write(_kProfile, jsonEncode(profile));

  /// Sign out: forget everything.
  Future<void> clear() async {
    _access = _refresh = _orgId = null;
    _loaded = true;
    for (final key in [_kAccess, _kRefresh, _kOrg, _kProfile]) {
      await _store.write(key, null);
    }
  }
}
