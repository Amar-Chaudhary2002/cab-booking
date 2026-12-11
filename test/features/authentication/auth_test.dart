import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/core/storage/token_storage.dart';
import 'package:ryvo_passenger/features/authentication/data/models/auth_models.dart';
import 'package:ryvo_passenger/features/authentication/domain/entities/session.dart';
import 'package:ryvo_passenger/features/authentication/domain/repositories/auth_repository.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/auth_session_cubit.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/login_cubit.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/register_cubit.dart';
import 'package:ryvo_passenger/shared/enums/user_role.dart';
import 'package:ryvo_passenger/shared/models/user_model.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/test_app.dart';

void main() {
  late FakeHttpAdapter api;

  setUp(() async {
    api = fakeAuthApi();
    await setUpTestDependencies(httpAdapter: api);
  });
  tearDown(sl.reset);

  group('models', () {
    test('UserModel parses the API user', () {
      final user = UserModel.fromJson(userJson()).toEntity();
      expect(user.id, 11);
      expect(user.fullName, 'Aarav Sharma');
      expect(user.phone, '9876543210');
      expect(user.role, 'customer');
      expect(user.isActive, isTrue);
      expect(user.createdAt, DateTime.parse('2026-12-10T09:33:34.419808'));
    });

    test('requests use the API field names', () {
      expect(
        const RegisterRequest(
          fullName: 'test',
          email: 'test@example.com',
          phone: '7049820851',
          password: 'amar@12345',
        ).toJson(),
        {
          'full_name': 'test',
          'email': 'test@example.com',
          'phone': '7049820851',
          'password': 'amar@12345',
        },
      );
      expect(
        const LoginRequest(
          emailOrPhone: 'test@example.com',
          password: 'amar@12345',
        ).toJson(),
        {'email_or_phone': 'test@example.com', 'password': 'amar@12345'},
      );
    });
  });

  group('AuthRepository', () {
    test('register posts the body and does not sign in', () async {
      final result = await sl<AuthRepository>().register(
        fullName: ' Priya Nair ',
        email: 'Priya@Example.com',
        phone: '9123456780',
        password: 'secret123',
      );

      expect(result.valueOrNull!.fullName, 'Priya Nair');
      expect(api.lastRequest.path, '/auth/register');
      expect(api.lastRequest.data, {
        'full_name': 'Priya Nair',
        'email': 'priya@example.com',
        'phone': '9123456780',
        'password': 'secret123',
      });
      expect(await sl<TokenStorage>().readAccessToken(), isNull);
    });

    test('login saves tokens and user; restoreSession reads them', () async {
      final result = await sl<AuthRepository>().login(
        emailOrPhone: 'aarav@example.com',
        password: 'secret123',
      );
      expect(result.valueOrNull!.id, 11);
      expect(await sl<TokenStorage>().readAccessToken(), isNotNull);
      expect(await sl<TokenStorage>().readRefreshToken(), isNotNull);

      final session = await sl<AuthRepository>().restoreSession();
      expect(session.status, SessionStatus.authenticated);
      expect(session.user!.email, 'aarav@example.com');
    });

    test('register accepts 201 Created', () async {
      api.responder = (_) => FakeResponse(201, userJson());
      final result = await sl<AuthRepository>().register(
        fullName: 'Aarav Sharma',
        email: 'aarav@example.com',
        phone: '9876543210',
        password: 'secret123',
      );
      expect(result.isOk, isTrue);
    });

    test('login rejects an unexpected success code', () async {
      // Login's contract is 200 OK; anything else is not trusted.
      api.responder = (_) => FakeResponse(202, loginJson());
      final result = await sl<AuthRepository>().login(
        emailOrPhone: 'aarav@example.com',
        password: 'secret123',
      );
      expect(result.failureOrNull, isA<ServerFailure>());
      expect(result.failureOrNull!.statusCode, 202);
    });

    test('a 200 body that does not match the model is caught', () async {
      // e.g. the backend renamed `access_token`: no crash, a typed failure.
      api.responder = (_) => const FakeResponse(200, {'token': 'x'});
      final result = await sl<AuthRepository>().login(
        emailOrPhone: 'aarav@example.com',
        password: 'secret123',
      );
      expect(result.failureOrNull, isA<UnexpectedFailure>());
      expect(
        result.failureOrNull!.message,
        'We received an unexpected response. Please try again.',
      );
    });

    test('wrong password returns the server message', () async {
      final result = await sl<AuthRepository>().login(
        emailOrPhone: 'aarav@example.com',
        password: 'nope',
      );
      expect(result.failureOrNull, isA<UnauthorizedFailure>());
      expect(result.failureOrNull!.statusCode, 401);
      expect(result.failureOrNull!.message, 'Invalid email/phone or password.');
    });

    test('logout revokes the refresh token, then clears the device', () async {
      await signIn();
      final refreshToken = await sl<TokenStorage>().readRefreshToken();
      await sl<AuthRepository>().logout();

      final call = api.lastRequest;
      expect(call.path, '/auth/logout');
      expect(call.data, {'refresh_token': refreshToken});
      expect(call.headers['Authorization'], startsWith('Bearer '));
      expect(
        (await sl<AuthRepository>().restoreSession()).status,
        SessionStatus.unauthenticated,
      );
    });
  });

  test('logout still signs out when the server is unreachable', () async {
    await signIn();
    api.responder = (_) => const FakeResponse(503, {'detail': 'Down'});
    await sl<AuthRepository>().logout();
    expect(
      (await sl<AuthRepository>().restoreSession()).status,
      SessionStatus.unauthenticated,
    );
  });

  test('the user role comes from the API', () {
    final driver = UserModel.fromJson(userJson(role: 'driver')).toEntity();
    final admin = UserModel.fromJson(userJson(role: 'admin')).toEntity();
    expect(driver.userRole, UserRole.driver);
    expect(admin.userRole, UserRole.admin);
    expect(
      UserModel.fromJson(userJson(role: 'other')).toEntity().userRole,
      UserRole.customer,
    );
  });

  group('LoginCubit', () {
    test('success carries the user', () async {
      final cubit = sl<LoginCubit>();
      await cubit.submit(
        emailOrPhone: 'aarav@example.com',
        password: 'secret123',
      );
      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.user!.fullName, 'Aarav Sharma');
    });

    test('401 puts the server message under the password', () async {
      final cubit = sl<LoginCubit>();
      await cubit.submit(emailOrPhone: 'aarav@example.com', password: 'nope');
      expect(cubit.state.status, StateStatus.failure);
      expect(cubit.state.failure!.isUnauthorized, isTrue);
      expect(cubit.state.fieldErrors, {
        'password': 'Invalid email/phone or password.',
      });
    });

    test('403 (disabled account) stays page-level', () async {
      api.responder = (_) =>
          const FakeResponse(403, {'detail': 'This account is disabled.'});
      final cubit = sl<LoginCubit>();
      await cubit.submit(emailOrPhone: 'aarav@example.com', password: 'x');
      expect(cubit.state.failure!.statusCode, 403);
      expect(cubit.state.fieldErrors, isEmpty);
      expect(cubit.state.errorMessage, 'This account is disabled.');
    });

    test('server field errors show under fields and clear on edit', () async {
      api.responder = (_) => const FakeResponse(422, {
        'detail': [
          {
            'loc': ['body', 'email_or_phone'],
            'msg': 'Field required',
          },
        ],
      });
      final cubit = sl<LoginCubit>();
      await cubit.submit(emailOrPhone: '', password: 'x');
      expect(cubit.state.failure!.statusCode, 422);
      expect(cubit.state.fieldErrors, {'email_or_phone': 'Field required'});

      cubit.clearFieldError('email_or_phone');
      expect(cubit.state.fieldErrors, isEmpty);
    });
  });

  group('RegisterCubit', () {
    Future<RegisterCubit> submit() async {
      final cubit = sl<RegisterCubit>();
      await cubit.submit(
        fullName: 'Priya Nair',
        email: 'priya@example.com',
        phone: '9123456780',
        password: 'secret123',
      );
      return cubit;
    }

    test('registers then signs in automatically', () async {
      final cubit = await submit();
      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.user, isNotNull);
      expect(api.requests.map((r) => r.path), [
        '/auth/register',
        '/auth/login',
      ]);
      expect(api.lastRequest.data, {
        'email_or_phone': 'priya@example.com',
        'password': 'secret123',
      });
    });

    test('duplicate account shows the server message', () async {
      api.responder = (_) => const FakeResponse(409, {
        'detail': 'An account with that email or phone already exists.',
      });
      final cubit = await submit();
      expect(cubit.state.status, StateStatus.failure);
      expect(cubit.state.failure!.isConflict, isTrue);
      expect(cubit.state.fieldErrors, isEmpty);
      expect(
        cubit.state.errorMessage,
        'An account with that email or phone already exists.',
      );
    });
  });

  group('AuthSessionCubit', () {
    test('signedIn and logout', () async {
      final cubit = sl<AuthSessionCubit>();
      final user = UserModel.fromJson(userJson()).toEntity();

      cubit.signedIn(user);
      expect(cubit.state.status, SessionStatus.authenticated);

      await cubit.logout();
      expect(cubit.state.status, SessionStatus.unauthenticated);
      expect(cubit.state.signOutReason, SignOutReason.userRequested);
    });
  });
}
