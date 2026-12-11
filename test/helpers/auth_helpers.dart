import 'dart:convert';

import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/mock/mock_session.dart';
import 'package:ryvo_passenger/core/storage/token_storage.dart';
import 'package:ryvo_passenger/features/authentication/data/datasources/auth_local_data_source.dart';
import 'package:ryvo_passenger/shared/models/user_model.dart';

import 'fake_http_adapter.dart';

/// An unsigned JWT whose `sub` is [userId], like the server issues.
String fakeJwt(String userId, {String type = 'access'}) {
  String part(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': userId, 'type': type})}.signature';
}

Map<String, dynamic> userJson({
  int id = 11,
  String fullName = 'Aarav Sharma',
  String email = 'aarav@example.com',
  String phone = '9876543210',
  String role = 'customer',
}) => {
  'id': id,
  'full_name': fullName,
  'email': email,
  'phone': phone,
  'role': role,
  'is_active': true,
  'created_at': '2026-12-10T09:33:34.419808',
};

Map<String, dynamic> loginJson({
  String sub = MockAuthConstants.demoUserId,
  Map<String, dynamic>? user,
}) => {
  'access_token': fakeJwt(sub),
  'refresh_token': fakeJwt(sub, type: 'refresh'),
  'token_type': 'bearer',
  'user': user ?? userJson(),
};

/// Stores a session the way a successful login does, without the network.
/// Mock backends identify the user by [userId] (the token's `sub`); the demo
/// user has seeded places, trips and notifications.
Future<String> signIn([String userId = MockAuthConstants.demoUserId]) async {
  await sl<TokenStorage>().saveTokens(
    accessToken: fakeJwt(userId),
    refreshToken: fakeJwt(userId, type: 'refresh'),
  );
  await sl<AuthLocalDataSource>().saveUser(UserModel.fromJson(userJson()));
  return userId;
}

/// Signs in as an account with no history in the mock backend.
Future<String> signInNewUser() => signIn('usr_new');

/// Fake auth server: accepts [password] for any email/phone; logins return a
/// token for [sub] and [user].
FakeHttpAdapter fakeAuthApi({
  String password = 'secret123',
  String sub = MockAuthConstants.demoUserId,
  Map<String, dynamic>? user,
}) {
  return FakeHttpAdapter((options) {
    final body = options.data as Map<String, dynamic>? ?? const {};
    return switch (options.path) {
      '/auth/register' => FakeResponse(201, {
        ...userJson(),
        'full_name': body['full_name'],
        'email': body['email'],
        'phone': body['phone'],
      }),
      '/auth/login' when body['password'] == password => FakeResponse(
        200,
        loginJson(sub: sub, user: user),
      ),
      '/auth/login' => const FakeResponse(401, {
        'detail': 'Invalid email/phone or password.',
      }),
      '/auth/logout' => const FakeResponse(200, {
        'message': 'Logged out successfully.',
      }),
      _ => const FakeResponse(404, {'detail': 'Not Found'}),
    };
  });
}
