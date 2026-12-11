import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/error/exception_mapper.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/error/result.dart';
import 'package:ryvo_passenger/core/network/api_exception.dart';

DioException _dio(DioExceptionType type, {int? status, Object? data}) {
  final options = RequestOptions(path: '/rides/1');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response<Object?>(
            requestOptions: options,
            statusCode: status,
            data: data,
          ),
  );
}

void main() {
  group('ApiException.fromDioException', () {
    test('timeouts map to RequestTimeoutException', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        expect(
          ApiException.fromDioException(_dio(type)),
          isA<RequestTimeoutException>(),
        );
      }
    });

    test('connection errors map to NoConnectionException', () {
      expect(
        ApiException.fromDioException(_dio(DioExceptionType.connectionError)),
        isA<NoConnectionException>(),
      );
    });

    test('an ApiException attached by the interceptor is reused', () {
      final error = DioException(
        requestOptions: RequestOptions(),
        error: const NotFoundException('gone'),
      );
      expect(ApiException.fromDioException(error), isA<NotFoundException>());
    });
  });

  group('ApiException.fromResponse', () {
    test('422 parses FastAPI field errors', () {
      final exception = ApiException.fromResponse(422, {
        'detail': [
          {
            'loc': ['body', 'email'],
            'msg': 'Value error, Email is already in use',
          },
          {
            'loc': ['body', 'email'],
            'msg': 'second',
          },
        ],
      });

      expect(exception, isA<ValidationException>());
      final validation = exception as ValidationException;
      expect(validation.message, 'Email is already in use');
      expect(validation.fieldErrors, {'email': 'Email is already in use'});
    });

    test('status codes map to the right type', () {
      expect(
        ApiException.fromResponse(401, null),
        isA<UnauthorizedException>(),
      );
      expect(
        ApiException.fromResponse(403, null),
        isA<UnauthorizedException>(),
      );
      expect(ApiException.fromResponse(404, null), isA<NotFoundException>());
      expect(
        ApiException.fromResponse(409, {'code': 'X'}),
        isA<ConflictException>(),
      );
      expect(ApiException.fromResponse(500, null), isA<ServerException>());
      expect(
        ApiException.fromResponse(503, 'not json'),
        isA<ServerException>(),
      );
    });

    test('malformed error body falls back to defaults', () {
      final exception = ApiException.fromResponse(400, {'errors': 'oops'});
      expect(exception, isA<ValidationException>());
      expect(exception.message, 'Some details are invalid.');
    });
  });

  group('mapApiException', () {
    test('server messages are not leaked for server errors', () {
      final failure = mapApiException(
        const ServerException(message: 'NullPointerException at line 42'),
      );
      expect(failure, const ServerFailure());
      expect(failure.message, isNot(contains('NullPointer')));
    });

    test('validation and conflict keep their user-facing message', () {
      expect(
        mapApiException(
          const ValidationException('Bad email', fieldErrors: {'email': 'Bad'}),
        ),
        const ValidationFailure(
          'Bad email',
          fieldErrors: {'email': 'Bad'},
          statusCode: 422,
        ),
      );
      expect(
        mapApiException(
          const ConflictException('Insufficient balance', code: 'LOW_BALANCE'),
        ),
        const BusinessFailure(
          'Insufficient balance',
          code: 'LOW_BALANCE',
          statusCode: 409,
        ),
      );
    });
  });

  group('guardApiCall', () {
    test('wraps success', () async {
      expect(await guardApiCall(() async => 7), const Ok(7));
    });

    test('maps ApiException, DioException and unknown errors', () async {
      expect(
        await guardApiCall<int>(() => throw const NoConnectionException()),
        const Err<int>(NetworkFailure()),
      );
      expect(
        await guardApiCall<int>(
          () => throw _dio(DioExceptionType.badResponse, status: 401),
        ),
        const Err<int>(UnauthorizedFailure()),
      );
      expect(
        await guardApiCall<int>(() => throw const FormatException('bad json')),
        const Err<int>(UnexpectedFailure()),
      );
    });
  });

  group('Failure keeps the HTTP status code', () {
    Failure fromStatus(int code, [Object? body]) =>
        mapApiException(ApiException.fromResponse(code, body));

    test('each status maps to the right failure and code', () {
      expect(fromStatus(400), isA<ValidationFailure>());
      expect(fromStatus(400).isBadRequest, isTrue);
      expect(fromStatus(401).isUnauthorized, isTrue);
      expect(fromStatus(403), isA<UnauthorizedFailure>());
      expect(fromStatus(403).isForbidden, isTrue);
      expect(fromStatus(404).isNotFound, isTrue);
      expect(fromStatus(409), isA<BusinessFailure>());
      expect(fromStatus(409).isConflict, isTrue);
      expect(fromStatus(422).isUnprocessable, isTrue);
      expect(fromStatus(503).statusCode, 503);
      expect(fromStatus(503).isServerError, isTrue);
    });

    test('no response means no status code', () {
      const offline = NetworkFailure();
      expect(offline.statusCode, isNull);
      expect(offline.isConnectivity, isTrue);
    });
  });
}
