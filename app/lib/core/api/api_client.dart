import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../features/auth/data/token_store.dart';
import 'api_exception.dart';

/// The one HTTP client for the whole app.
///
/// An *interceptor* runs on every request/response:
/// - adds `Authorization: Bearer <token>` and `X-Org-Id`;
/// - when the server says 401 (access token expired, every 15 min), it
///   swaps the refresh token for new tokens ONCE and repeats the request,
///   so screens never deal with expiry. If that fails, the session is over.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.tokens,
    this.onSessionExpired,
    HttpClientAdapter? adapter,
  }) : dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 30),
           contentType: 'application/json',
         ),
       ) {
    if (adapter != null) dio.httpClientAdapter = adapter;
    dio.interceptors.add(
      // "Queued": while one request refreshes the token, others wait for it
      // instead of all refreshing at once.
      QueuedInterceptorsWrapper(onRequest: _addHeaders, onError: _refreshOn401),
    );
  }

  final Dio dio;
  final TokenStore tokens;

  /// Called when the refresh token is rejected: the user must sign in again.
  final void Function()? onSessionExpired;

  Future<void> _addHeaders(RequestOptions options, RequestInterceptorHandler handler) async {
    final access = await tokens.accessToken();
    final org = await tokens.orgId();
    if (access != null) options.headers['Authorization'] = 'Bearer $access';
    if (org != null) options.headers['X-Org-Id'] = org;
    handler.next(options);
  }

  Future<void> _refreshOn401(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    final refresh = await tokens.refreshToken();
    // Never refresh for the calls that hand out tokens (that could loop).
    // NOT every /v1/auth/ path: /v1/auth/me must refresh like any other call,
    // or reopening the app after 15 minutes signs you out (a real bug).
    final isAuthCall = const {
      '/v1/auth/login',
      '/v1/auth/register',
      '/v1/auth/refresh',
      '/v1/auth/logout',
    }.contains(request.path);
    if (error.response?.statusCode != 401 ||
        isAuthCall ||
        refresh == null ||
        request.extra['retried'] == true) {
      return handler.next(error);
    }
    try {
      // A separate Dio without interceptors, so this call can't loop.
      final fresh = Dio(BaseOptions(baseUrl: dio.options.baseUrl))
        ..httpClientAdapter = dio.httpClientAdapter;
      final response = await fresh.post<Map<String, dynamic>>(
        '/v1/auth/refresh',
        data: {'refreshToken': refresh},
      );
      await tokens.saveTokens(
        access: response.data!['accessToken'] as String,
        refresh: response.data!['refreshToken'] as String,
      );
      request
        ..headers['Authorization'] = 'Bearer ${response.data!['accessToken']}'
        ..extra['retried'] = true;
      handler.resolve(await dio.fetch<dynamic>(request));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) onSessionExpired?.call();
      handler.next(e.response?.statusCode == 401 ? error : e);
    }
  }

  // Small wrappers that turn Dio errors into ApiException.

  Future<T> get<T>(String path, {Map<String, Object?>? query}) =>
      _call(() => dio.get<T>(path, queryParameters: query));

  Future<T> post<T>(String path, [Object? body]) => _call(() => dio.post<T>(path, data: body));

  Future<T> put<T>(String path, [Object? body]) => _call(() => dio.put<T>(path, data: body));

  Future<T> patch<T>(String path, [Object? body]) => _call(() => dio.patch<T>(path, data: body));

  Future<void> delete(String path) => _call(() => dio.delete<void>(path));

  Future<Uint8List> getBytes(String path) async {
    final data = await _call(
      () => dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes)),
    );
    return Uint8List.fromList(data);
  }

  /// multipart/form-data upload (how files are sent over HTTP).
  Future<T> putMultipart<T>(
    String path, {
    required Map<String, String> fields,
    required Uint8List bytes,
    required String mime,
  }) {
    final parts = mime.split('/');
    return _call(
      () => dio.put<T>(
        path,
        data: FormData.fromMap({
          ...fields,
          'file': MultipartFile.fromBytes(
            bytes,
            filename: 'upload.${parts.last}',
            contentType: DioMediaType(parts.first, parts.last),
          ),
        }),
      ),
    );
  }

  Future<T> _call<T>(Future<Response<T>> Function() send) async {
    try {
      return (await send()).data as T;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
