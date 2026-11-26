import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/config.dart';
import '../../core/database/app_database.dart';
import '../../core/storage/key_value_store.dart';
import 'data/session.dart';
import 'data/token_store.dart';

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => TokenStore(ref.watch(keyValueStoreProvider)),
);

final apiBaseUrlProvider = Provider<String>((ref) => apiBaseUrl);

/// Null = the real network. Tests put a fake server here.
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    baseUrl: ref.watch(apiBaseUrlProvider),
    tokens: ref.watch(tokenStoreProvider),
    // Looked up lazily: the session controller itself uses this client.
    onSessionExpired: () => ref.read(sessionProvider.notifier).expire(),
    adapter: ref.watch(httpAdapterProvider),
  ),
);

/// The current session. `null` = signed out.
///
/// An *AsyncNotifier*: its state is an AsyncValue (loading / error / data),
/// because finding out whether we're signed in takes a moment at start-up.
class SessionController extends AsyncNotifier<Session?> {
  ApiClient get _api => ref.read(apiClientProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  /// Start-up: if we have tokens, load the profile from the server.
  /// OFFLINE? Use the profile saved last time, so field work isn't blocked
  /// by a missing signal.
  @override
  Future<Session?> build() async {
    if (await _tokens.refreshToken() == null) return null;
    try {
      return await _loadProfile();
    } on ApiException catch (e) {
      if (!e.isNetwork) {
        await _tokens.clear();
        return null;
      }
      final cached = await _tokens.profile();
      return cached == null ? null : _sessionFrom(cached, await _tokens.orgId());
    }
  }

  Future<void> login({required String email, required String password}) =>
      _authenticate('/v1/auth/login', {'email': email, 'password': password});

  Future<void> register({required String name, required String email, required String password}) =>
      _authenticate('/v1/auth/register', {'name': name, 'email': email, 'password': password});

  Future<void> _authenticate(String path, Map<String, String> body) async {
    final result = await _api.post<Map<String, dynamic>>(path, body);
    await _tokens.saveTokens(
      access: result['accessToken'] as String,
      refresh: result['refreshToken'] as String,
    );
    state = AsyncData(await _loadProfile());
  }

  Future<void> selectOrg(String orgId) async {
    await _tokens.saveOrgId(orgId);
    state = AsyncData(state.value?.copyWith(currentOrgId: orgId));
  }

  Future<void> createOrg(String name) async {
    final org = await _api.post<Map<String, dynamic>>('/v1/orgs', {'name': name});
    await _tokens.saveOrgId(org['id'] as String);
    state = AsyncData(await _loadProfile());
  }

  /// Leaves the current org selected-less (back to the org picker).
  Future<void> switchOrg() async {
    await _tokens.saveOrgId(null);
    final current = state.value;
    if (current != null) {
      state = AsyncData(Session(user: current.user, orgs: current.orgs));
    }
  }

  Future<void> logout() async {
    // A shared phone must not show the previous person's audits.
    await ref.read(appDatabaseProvider).clearAll();
    final refresh = await _tokens.refreshToken();
    if (refresh != null) {
      // Best effort: if we're offline, the token simply expires later.
      unawaited(_api.post<void>('/v1/auth/logout', {'refreshToken': refresh}).catchError((_) {}));
    }
    await _tokens.clear();
    state = const AsyncData(null);
  }

  /// The server rejected our refresh token: sign out locally.
  Future<void> expire() async {
    // Keep local work: the same person usually signs straight back in.
    await _tokens.clear();
    state = const AsyncData(null);
  }

  Future<Session> _loadProfile() async {
    final me = await _api.get<Map<String, dynamic>>('/v1/auth/me');
    await _tokens.saveProfile(me);
    var orgId = await _tokens.orgId();
    final session = _sessionFrom(me, orgId);
    // Only one org? Pick it automatically. Removed from the saved one? Unset it.
    if (session.currentOrg == null) {
      orgId = session.orgs.length == 1 ? session.orgs.single.id : null;
      await _tokens.saveOrgId(orgId);
      return _sessionFrom(me, orgId);
    }
    return session;
  }

  Session _sessionFrom(Map<String, Object?> me, String? orgId) => Session(
    user: AppUser.fromJson(me),
    orgs: [
      for (final o in (me['orgs'] as List? ?? const []))
        OrgMembership.fromJson(Map<String, Object?>.from(o as Map)),
    ],
    currentOrgId: orgId,
  );
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session?>(SessionController.new);

/// The active membership. Screens inside the app shell can rely on it.
final currentOrgProvider = Provider<OrgMembership?>(
  (ref) => ref.watch(sessionProvider).value?.currentOrg,
);
