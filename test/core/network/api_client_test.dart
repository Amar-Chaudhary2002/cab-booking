import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/network/api_client.dart';
import 'package:ryvo_passenger/core/network/api_exception.dart';
import 'package:ryvo_passenger/core/network/auth_interceptor.dart';
import 'package:ryvo_passenger/core/services/session_events.dart';
import 'package:ryvo_passenger/core/storage/secure_storage_service.dart';
import 'package:ryvo_passenger/core/storage/token_storage.dart';

import '../../helpers/fake_http_adapter.dart';

void main() {
  late FakeHttpAdapter adapter;
  late TokenStorage tokens;
  late SessionEvents sessionEvents;
  late ApiClient client;

  setUp(() {
    adapter = FakeHttpAdapter((_) => const FakeResponse(200, {'ok': true}));
    tokens = TokenStorage(InMemorySecureStorageService());
    sessionEvents = SessionEvents();
    client = ApiClient(
      baseUrl: 'https://api.test.example/api/v1',
      enableLogs: false,
      httpClientAdapter: adapter,
      interceptors: (bareDio) => [
        AuthInterceptor(
          tokenStorage: tokens,
          sessionEvents: sessionEvents,
          bareDio: bareDio,
        ),
      ],
    );
  });

  tearDown(() async {
    client.close();
    await sessionEvents.dispose();
  });

  test('sends JSON with global headers and base URL', () async {
    final response = await client.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'a': 1},
      requiresAuth: false,
    );

    expect(response.statusCode, 200);
    expect(response.isOk, isTrue);
    expect(response.data, {'ok': true});
    final request = adapter.lastRequest;
    expect(
      request.uri.toString(),
      'https://api.test.example/api/v1/auth/login',
    );
    expect(request.contentType, Headers.jsonContentType);
    expect(request.headers[Headers.acceptHeader], Headers.jsonContentType);
    expect(request.headers['ngrok-skip-browser-warning'], 'true');
  });

  test('returns 201 Created as-is', () async {
    adapter.responder = (_) => const FakeResponse(201, {'id': 11});
    final response = await client.post<Map<String, dynamic>>(
      '/auth/register',
      requiresAuth: false,
    );
    expect(response.statusCode, 201);
    expect(response.isCreated, isTrue);
  });

  test('adds the bearer token only to protected requests', () async {
    await tokens.saveTokens(accessToken: 'abc', refreshToken: 'r');

    await client.get<void>('/auth/me');
    expect(adapter.lastRequest.headers['Authorization'], 'Bearer abc');

    await client.post<void>('/auth/login', requiresAuth: false);
    expect(adapter.lastRequest.headers.containsKey('Authorization'), isFalse);
  });

  group('errors become ApiExceptions', () {
    Future<ApiException> failWith(int status, Object body) async {
      adapter.responder = (_) => FakeResponse(status, body);
      try {
        await client.post<void>('/auth/register', requiresAuth: false);
      } on ApiException catch (e) {
        return e;
      }
      fail('expected an ApiException');
    }

    test('FastAPI detail string', () async {
      final e = await failWith(409, {
        'detail': 'An account with that email or phone already exists.',
      });
      expect(e, isA<ConflictException>());
      expect(e.message, 'An account with that email or phone already exists.');
    });

    test('FastAPI 422 field list', () async {
      final e = await failWith(422, {
        'detail': [
          {
            'loc': ['body', 'email'],
            'msg': 'value is not a valid email address',
          },
          {
            'loc': ['body', 'password'],
            'msg': 'String should have at least 8 characters',
          },
        ],
      });
      expect(e, isA<ValidationException>());
      expect((e as ValidationException).fieldErrors, {
        'email': 'value is not a valid email address',
        'password': 'String should have at least 8 characters',
      });
      expect(e.message, 'value is not a valid email address');
    });

    test('401 keeps the server message', () async {
      final e = await failWith(401, {
        'detail': 'Invalid email/phone or password.',
      });
      expect(
        (e as UnauthorizedException).serverMessage,
        'Invalid email/phone or password.',
      );
    });

    test('non-JSON body falls back to defaults', () async {
      final e = await failWith(502, 'Bad gateway');
      expect(e, isA<ServerException>());
      expect(e.statusCode, 502);
    });
  });

  group('token refresh', () {
    late int refreshCalls;
    late List<SessionEvent> events;

    /// Protected calls accept only `new-access`; refresh answers [refresh].
    void serve({
      FakeResponse refresh = const FakeResponse(200, {
        'access_token': 'new-access',
        'refresh_token': 'new-refresh',
        'token_type': 'bearer',
      }),
    }) {
      adapter.responder = (options) {
        if (options.path == '/auth/refresh') {
          refreshCalls++;
          return refresh;
        }
        if (options.path == '/auth/login') {
          return const FakeResponse(401, {'detail': 'Invalid credentials'});
        }
        return options.headers['Authorization'] == 'Bearer new-access'
            ? const FakeResponse(200, {'ok': true})
            : const FakeResponse(401, {'detail': 'Token expired'});
      };
    }

    setUp(() async {
      refreshCalls = 0;
      events = [];
      sessionEvents.stream.listen(events.add);
      await tokens.saveTokens(accessToken: 'old', refreshToken: 'refresh-1');
    });

    test('401 -> refresh (200) -> retries with the new token', () async {
      serve();
      final response = await client.get<Map<String, dynamic>>('/rides');

      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(
        adapter.requests.firstWhere((r) => r.path == '/auth/refresh').data,
        {'refresh_token': 'refresh-1'},
      );
      expect(await tokens.readAccessToken(), 'new-access');
      expect(await tokens.readRefreshToken(), 'new-refresh');
      expect(events, isEmpty);
    });

    test('parallel 401s refresh only once (tokens rotate)', () async {
      serve();
      final results = await Future.wait([
        client.get<Map<String, dynamic>>('/a'),
        client.get<Map<String, dynamic>>('/b'),
        client.get<Map<String, dynamic>>('/c'),
      ]);
      expect(results.map((r) => r.statusCode), [200, 200, 200]);
      expect(refreshCalls, 1);
    });

    test('rejected refresh token signs the user out', () async {
      serve(refresh: const FakeResponse(401, {'detail': 'Invalid token'}));
      await expectLater(
        client.get<void>('/rides'),
        throwsA(isA<UnauthorizedException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(events, [SessionEvent.expired]);
    });

    test('server error during refresh keeps the session', () async {
      serve(refresh: const FakeResponse(503, {'detail': 'Down'}));
      await expectLater(
        client.get<void>('/rides'),
        throwsA(isA<UnauthorizedException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);
    });

    test('a 401 from login is not treated as expiry', () async {
      serve();
      await expectLater(
        client.post<void>('/auth/login', requiresAuth: false),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(refreshCalls, 0);
      expect(events, isEmpty);
    });
  });
}
