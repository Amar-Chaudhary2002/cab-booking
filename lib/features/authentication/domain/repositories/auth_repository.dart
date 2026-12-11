import '../../../../shared/entities/app_user.dart';
import '../entities/session.dart';

abstract interface class AuthRepository {
  /// Creates the account. Does not sign in: the API returns no tokens.
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  });

  /// Signs in and saves the tokens and user on the device.
  Future<AppUser> login({
    required String emailOrPhone,
    required String password,
  });

  /// Reads the saved session without a network call.
  Future<Session> restoreSession();

  /// Revokes the refresh token on the server (best effort), then always
  /// clears the session on this device.
  Future<void> logout();

  /// Clears the session on this device only (e.g. the server already
  /// rejected the tokens).
  Future<void> clearSession();
}
