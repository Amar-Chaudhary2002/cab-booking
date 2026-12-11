import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../services/session_events.dart';
import '../storage/token_storage.dart';
import 'api_endpoints.dart';
import 'api_log_interceptor.dart';
import 'status_code.dart';

/// Adds `Authorization: Bearer <token>` to protected requests and renews an
/// expired access token transparently:
///
/// 1. A protected call returns 401.
/// 2. `POST /auth/refresh` with the stored refresh token (200 → new pair).
/// 3. The original call is retried once with the new access token.
/// 4. If the refresh token is rejected too, the user is signed out.
///
/// It is a [QueuedInterceptor], so when several calls fail at once only the
/// first one refreshes; the others see the new token and just retry. That
/// matters because the server rotates refresh tokens: each works only once.
///
/// Public endpoints (register, login) opt out with
/// `ApiClient.post(..., requiresAuth: false)`.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this._tokenStorage,
    required this._sessionEvents,
    required this._bareDio,
  });

  /// Key in [RequestOptions.extra]; false for public endpoints.
  static const String requiresAuthKey = 'requiresAuth';
  static const String _retriedKey = 'retriedAfterRefresh';

  final TokenStorage _tokenStorage;
  final SessionEvents _sessionEvents;

  /// Same base URL and transport, but without this interceptor, so the
  /// refresh call and the retry cannot loop back here.
  final Dio _bareDio;

  static bool _requiresAuth(RequestOptions options) =>
      options.extra[requiresAuthKey] != false;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_requiresAuth(options)) {
      final token = await _tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final isExpiredToken =
        err.response?.statusCode == StatusCode.unauthorized &&
        _requiresAuth(options) &&
        options.extra[_retriedKey] != true;
    if (!isExpiredToken) return handler.next(err);

    var token = await _tokenStorage.readAccessToken();
    if (token == null) return handler.next(err);

    // Another queued call may already have refreshed while this one waited.
    final sentToken = options.headers['Authorization'] == 'Bearer $token';
    if (sentToken) {
      if (kDebugMode) {
        ApiLogInterceptor.note(
          '401 on ${options.method} ${options.path}: refreshing the token',
        );
      }
      final result = await _refresh();
      switch (result) {
        case _RefreshResult.rejected:
          _sessionEvents.emit(SessionEvent.expired);
          return handler.next(err);
        case _RefreshResult.unavailable:
          return handler.next(err); // offline/5xx: keep the session
        case _RefreshResult.renewed:
          token = await _tokenStorage.readAccessToken();
      }
    }

    try {
      final retried = await _bareDio.fetch<dynamic>(
        options.copyWith(
          headers: {...options.headers, 'Authorization': 'Bearer $token'},
          extra: {...options.extra, _retriedKey: true},
        ),
      );
      handler.resolve(retried);
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<_RefreshResult> _refresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null) return _RefreshResult.rejected;
    try {
      final response = await _bareDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refresh_token': refreshToken},
      );
      final json = response.data;
      if ((response.statusCode == StatusCode.ok ||
              response.statusCode == StatusCode.created) &&
          json != null) {
        await _tokenStorage.saveTokens(
          accessToken: json['access_token'] as String,
          refreshToken: json['refresh_token'] as String,
        );
        return _RefreshResult.renewed;
      }
      return _RefreshResult.rejected;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      return code == StatusCode.unauthorized || code == StatusCode.forbidden
          ? _RefreshResult.rejected
          : _RefreshResult.unavailable;
    }
  }
}

enum _RefreshResult { renewed, rejected, unavailable }
