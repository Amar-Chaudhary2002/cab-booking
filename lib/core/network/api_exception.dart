import 'dart:developer' as developer;

import 'package:dio/dio.dart';

/// Data-layer exception thrown by remote *and* mock data sources.
///
/// Repositories convert these into domain `Failure`s via
/// `exception_mapper.dart`, so the UI never sees Dio types.
sealed class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// User-safe message: from the server when it sent one, otherwise a default.
  final String message;
  final int? statusCode;

  @override
  String toString() => '$runtimeType($statusCode): $message';

  /// Translates any [DioException] into a typed [ApiException].
  static ApiException fromDioException(DioException error) {
    final inner = error.error;
    if (inner is ApiException) return inner;

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const RequestTimeoutException(),
      DioExceptionType.cancel => const RequestCancelledException(),
      DioExceptionType.badCertificate => const ServerException(
        message: 'Secure connection failed.',
      ),
      DioExceptionType.badResponse => fromResponse(
        error.response?.statusCode,
        error.response?.data,
      ),
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => const NoConnectionException(),
    };
  }

  /// A 2xx response the caller did not expect (e.g. 200 where 201 is the
  /// contract), so its body cannot be trusted.
  static ApiException unexpectedStatus(int statusCode) => ServerException(
    message: 'Unexpected response from the server.',
    statusCode: statusCode,
  );

  /// The server answered with a success code but the body does not match the
  /// model (missing field, wrong type). Logged with the stack trace so the
  /// mismatch is easy to find; the user sees a friendly message.
  static ApiException invalidResponse(
    Object error,
    StackTrace stackTrace, {
    required String endpoint,
  }) {
    developer.log(
      'Response of $endpoint does not match the model',
      name: 'ApiClient',
      error: error,
      stackTrace: stackTrace,
    );
    return InvalidResponseException(endpoint: endpoint, cause: error);
  }

  /// Builds an exception from an HTTP status code and a FastAPI error body:
  ///
  /// ```json
  /// { "detail": "Email already registered" }
  /// { "detail": [ { "loc": ["body", "email"], "msg": "Invalid email" } ] }
  /// ```
  static ApiException fromResponse(int? statusCode, Object? body) {
    final error = _ErrorBody.parse(body);
    final message = error.message;

    return switch (statusCode) {
      400 || 422 => ValidationException(
        message ?? 'Some details are invalid.',
        statusCode: statusCode,
        fieldErrors: error.fieldErrors,
      ),
      401 ||
      403 => UnauthorizedException(message: message, statusCode: statusCode),
      404 => NotFoundException(message ?? 'Not found.'),
      409 => ConflictException(message ?? 'Request conflicts with the server.'),
      _ => ServerException(
        message: message ?? 'Server error.',
        statusCode: statusCode,
      ),
    };
  }
}

final class NoConnectionException extends ApiException {
  const NoConnectionException([super.message = 'No connection.']);
}

final class RequestTimeoutException extends ApiException {
  const RequestTimeoutException([super.message = 'Request timed out.']);
}

final class RequestCancelledException extends ApiException {
  const RequestCancelledException([super.message = 'Request cancelled.']);
}

/// 401/403. [message] is null when the server did not explain why.
final class UnauthorizedException extends ApiException {
  const UnauthorizedException({String? message, int? statusCode})
    : serverMessage = message,
      super(message ?? 'Unauthorized.', statusCode: statusCode ?? 401);

  final String? serverMessage;
}

final class NotFoundException extends ApiException {
  const NotFoundException([super.message = 'Not found.'])
    : super(statusCode: 404);
}

final class ValidationException extends ApiException {
  const ValidationException(
    super.message, {
    int? statusCode,
    this.fieldErrors = const {},
  }) : super(statusCode: statusCode ?? 422);

  /// API field name (e.g. `email`) -> message.
  final Map<String, String> fieldErrors;
}

/// The request was valid but conflicts with server state. [code] is
/// machine-readable.
final class ConflictException extends ApiException {
  const ConflictException(super.message, {this.code}) : super(statusCode: 409);

  final String? code;
}

/// A 2xx body that could not be parsed into the expected model.
final class InvalidResponseException extends ApiException {
  const InvalidResponseException({required this.endpoint, this.cause})
    : super('Unexpected response from the server.', statusCode: null);

  final String endpoint;
  final Object? cause;
}

final class ServerException extends ApiException {
  const ServerException({String message = 'Server error.', int? statusCode})
    : super(message, statusCode: statusCode ?? 500);
}

/// Reads `detail` (FastAPI) or `message` from an error body, leniently.
final class _ErrorBody {
  const _ErrorBody(this.message, this.fieldErrors);

  final String? message;
  final Map<String, String> fieldErrors;

  static _ErrorBody parse(Object? body) {
    if (body is! Map) return const _ErrorBody(null, {});
    final detail = body['detail'] ?? body['message'];

    if (detail is String) return _ErrorBody(detail, const {});

    if (detail is List) {
      final fields = <String, String>{};
      String? first;
      for (final item in detail.whereType<Map<Object?, Object?>>()) {
        final msg = item['msg']?.toString();
        if (msg == null) continue;
        first ??= msg;
        final loc = item['loc'];
        if (loc is List && loc.isNotEmpty) {
          fields.putIfAbsent(loc.last.toString(), () => _clean(msg));
        }
      }
      return _ErrorBody(first == null ? null : _clean(first), fields);
    }
    return const _ErrorBody(null, {});
  }

  /// Pydantic prefixes custom errors with "Value error, ".
  static String _clean(String msg) => msg.replaceFirst('Value error, ', '');
}
