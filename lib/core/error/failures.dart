import 'package:equatable/equatable.dart';

import '../network/status_code.dart';

/// Domain-level failure. Pure Dart: no Dio or Flutter types.
///
/// Repositories and use cases **throw** a [Failure]; cubits and blocs catch
/// it with `try { ... } on Failure catch (failure) { ... }`.
///
/// [message] is always safe to show to users. [statusCode] is the HTTP status
/// the server answered with, or null when no response arrived (offline,
/// timeout) or the failure did not come from the network.
sealed class Failure extends Equatable implements Exception {
  const Failure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isBadRequest => statusCode == StatusCode.badRequest;
  bool get isUnauthorized => statusCode == StatusCode.unauthorized;
  bool get isForbidden => statusCode == StatusCode.forbidden;
  bool get isNotFound => statusCode == StatusCode.notFound;
  bool get isConflict => statusCode == StatusCode.conflict;
  bool get isUnprocessable => statusCode == StatusCode.unprocessableEntity;
  bool get isServerError => StatusCode.isServerError(statusCode);

  /// The request never got an answer: retrying may help.
  bool get isConnectivity => this is NetworkFailure || this is TimeoutFailure;

  @override
  List<Object?> get props => [message, statusCode];
}

/// No connectivity or DNS failure.
final class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message =
        'No internet connection. Please check your network and try again.',
  ]);
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure([
    super.message = 'The request took too long. Please try again.',
  ]);
}

/// 5xx or an otherwise unexpected server response.
final class ServerFailure extends Failure {
  const ServerFailure([
    super.message =
        'Something went wrong on our side. Please try again shortly.',
  ]) : super(statusCode: StatusCode.internalServerError);

  const ServerFailure.withStatus(int statusCode)
    : super(
        'Something went wrong on our side. Please try again shortly.',
        statusCode: statusCode,
      );
}

/// 401 (missing, invalid or expired credentials) or 403 (not allowed).
final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Your session has expired. Please sign in again.',
    int statusCode = StatusCode.unauthorized,
  ]) : super(statusCode: statusCode);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([
    super.message = "We couldn't find what you were looking for.",
  ]) : super(statusCode: StatusCode.notFound);
}

/// 400/422: input rejected by the server, or by a domain rule (no status).
final class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    this.fieldErrors = const {},
    super.statusCode,
  });

  /// API field name -> user-facing error.
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, statusCode, fieldErrors];
}

/// 409, or a business rule violated in the domain (e.g. an invalid ride
/// status transition or a declined payment). [code] is machine-readable.
final class BusinessFailure extends Failure {
  const BusinessFailure(super.message, {this.code, super.statusCode});

  final String? code;

  @override
  List<Object?> get props => [message, statusCode, code];
}

final class LocationPermissionFailure extends Failure {
  const LocationPermissionFailure({this.permanentlyDenied = false})
    : super(
        permanentlyDenied
            ? 'Location access is turned off for Ryvo. Enable it in Settings to use your current location.'
            : 'Allow location access so we can find your pickup point.',
      );

  final bool permanentlyDenied;

  @override
  List<Object?> get props => [message, permanentlyDenied];
}

final class LocationServiceDisabledFailure extends Failure {
  const LocationServiceDisabledFailure([
    super.message = 'Location services are turned off. Turn them on to use your current location.',
  ]);
}

final class CacheFailure extends Failure {
  const CacheFailure([
    super.message = "We couldn't access data saved on this device.",
  ]);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([
    super.message = 'Something unexpected happened. Please try again.',
  ]);
}
