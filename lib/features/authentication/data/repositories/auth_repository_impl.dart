import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/entities/app_user.dart';
import '../../domain/entities/session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_models.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({required this._remote, required this._local});

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) {
    return guardApiCall(() async {
      final user = await _remote.register(
        RegisterRequest(
          fullName: fullName.trim(),
          email: email.trim().toLowerCase(),
          phone: phone.trim(),
          password: password,
        ),
      );
      return user.toEntity();
    });
  }

  @override
  Future<AppUser> login({
    required String emailOrPhone,
    required String password,
  }) {
    return guardApiCall(() async {
      final response = await _remote.login(
        LoginRequest(emailOrPhone: emailOrPhone.trim(), password: password),
      );
      await _local.saveTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );
      await _local.saveUser(response.user);
      return response.user.toEntity();
    });
  }

  @override
  Future<Session> restoreSession() async {
    try {
      if (!await _local.hasToken()) return const Session.unauthenticated();
      final user = await _local.readUser();
      if (user == null) {
        await _local.clear();
        return const Session.unauthenticated();
      }
      return Session.authenticated(user.toEntity());
    } on Object {
      // Unreadable secure storage: start clean instead of crashing.
      await _local.clear().catchError((Object _) {});
      return const Session.unauthenticated();
    }
  }

  @override
  Future<void> logout() async {
    final refreshToken = await _local.readRefreshToken();
    if (refreshToken != null) {
      // Signing out must work offline too, so a failed call is ignored.
      await guardApiCall(() => _remote.logout(refreshToken));
    }
    await _local.clear();
  }

  @override
  Future<void> clearSession() => _local.clear();
}
