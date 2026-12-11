import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_exception.dart';
import 'api_log_interceptor.dart';
import 'api_response.dart';
import 'auth_interceptor.dart';

/// The one HTTP client every remote data source uses.
///
/// JSON headers, base URL, timeouts, auth and logging are configured once
/// here, so a data source only names the path and the body, then checks the
/// status code it expects:
///
/// ```dart
/// final response = await client.post<Map<String, dynamic>>(
///   ApiEndpoints.login,
///   data: request.toJson(),
///   requiresAuth: false,
/// );
/// if (response.statusCode == StatusCode.ok ||
///     response.statusCode == StatusCode.created) {
///   return LoginResponse.fromJson(response.data);
/// }
/// throw ApiException.unexpectedStatus(response.statusCode);
/// ```
///
/// 2xx responses are returned as [ApiResponse]; every other status, and any
/// transport error, is thrown as an [ApiException] that keeps the code.
class ApiClient {
  ApiClient({
    required String baseUrl,
    List<Interceptor> Function(Dio bareDio)? interceptors,
    bool enableLogs = kDebugMode,
    HttpClientAdapter? httpClientAdapter,
  }) : dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 20),
           receiveTimeout: const Duration(seconds: 20),
           sendTimeout: const Duration(seconds: 20),
           contentType: Headers.jsonContentType,
           headers: const {
             Headers.acceptHeader: Headers.jsonContentType,
             // Skips ngrok's browser warning page on free tunnels.
             'ngrok-skip-browser-warning': 'true',
           },
         ),
       ) {
    // Same configuration without the auth interceptor: used for the refresh
    // call and the retry, so they never loop back into it.
    final bareDio = Dio(dio.options.copyWith());
    if (httpClientAdapter != null) {
      dio.httpClientAdapter = httpClientAdapter;
      bareDio.httpClientAdapter = httpClientAdapter;
    }
    if (interceptors != null) dio.interceptors.addAll(interceptors(bareDio));
    // Last in the chain, so the logged request already carries the bearer
    // token added by the auth interceptor.
    if (enableLogs) {
      dio.interceptors.add(ApiLogInterceptor());
      bareDio.interceptors.add(ApiLogInterceptor());
    }
  }

  final Dio dio;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    bool requiresAuth = true,
  }) => _send<T>(
    () => dio.get<T>(
      path,
      queryParameters: query,
      options: _options(requiresAuth),
    ),
  );

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) => _send<T>(
    () => dio.post<T>(path, data: data, options: _options(requiresAuth)),
  );

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) => _send<T>(
    () => dio.put<T>(path, data: data, options: _options(requiresAuth)),
  );

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) => _send<T>(
    () => dio.patch<T>(path, data: data, options: _options(requiresAuth)),
  );

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) => _send<T>(
    () => dio.delete<T>(path, data: data, options: _options(requiresAuth)),
  );

  void close() => dio.close(force: true);

  static Options _options(bool requiresAuth) =>
      Options(extra: {AuthInterceptor.requiresAuthKey: requiresAuth});

  Future<ApiResponse<T>> _send<T>(
    Future<Response<T>> Function() request,
  ) async {
    try {
      final response = await request();
      return ApiResponse<T>(
        statusCode: response.statusCode ?? 0,
        data: response.data as T,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
