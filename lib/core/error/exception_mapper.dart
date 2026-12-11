import 'dart:developer' as developer;

import 'package:dio/dio.dart';

import '../network/api_exception.dart';
import '../network/status_code.dart';
import 'failures.dart';

/// Maps a data-layer [ApiException] into a domain [Failure].
///
/// Server messages are used for validation, auth and business errors, where
/// the API returns user-facing text (e.g. "Invalid credentials"). All other
/// cases use friendly defaults so internal details never reach the UI.
Failure mapApiException(ApiException exception) {
  return switch (exception) {
    NoConnectionException() => const NetworkFailure(),
    RequestTimeoutException() => const TimeoutFailure(),
    RequestCancelledException() => const UnexpectedFailure(),
    UnauthorizedException(:final serverMessage, :final statusCode) =>
      UnauthorizedFailure(
        serverMessage ?? const UnauthorizedFailure().message,
        statusCode ?? StatusCode.unauthorized,
      ),
    NotFoundException() => const NotFoundFailure(),
    ValidationException(
      :final message,
      :final fieldErrors,
      :final statusCode,
    ) =>
      ValidationFailure(
        message,
        fieldErrors: fieldErrors,
        statusCode: statusCode,
      ),
    ConflictException(:final message, :final code, :final statusCode) =>
      BusinessFailure(message, code: code, statusCode: statusCode),
    InvalidResponseException() => const UnexpectedFailure(
      'We received an unexpected response. Please try again.',
    ),
    ServerException(:final statusCode) => ServerFailure.withStatus(
      statusCode ?? StatusCode.internalServerError,
    ),
  };
}

/// Runs a data-source call and returns its value, or throws a [Failure].
///
/// Every repository implementation wraps its calls with this, so whatever
/// goes wrong (HTTP error, offline, bad JSON) reaches the cubit as a
/// [Failure] it can catch.
Future<T> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on Failure {
    rethrow;
  } on ApiException catch (e) {
    throw mapApiException(e);
  } on DioException catch (e) {
    throw mapApiException(ApiException.fromDioException(e));
  } catch (e, stackTrace) {
    // Unknown errors (e.g. JSON shape mismatch) are logged, never shown.
    developer.log(
      'Unexpected repository error',
      name: 'guardApiCall',
      error: e,
      stackTrace: stackTrace,
    );
    throw const UnexpectedFailure();
  }
}
