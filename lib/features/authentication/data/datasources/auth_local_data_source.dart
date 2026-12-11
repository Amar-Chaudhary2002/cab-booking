import 'dart:convert';

import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../shared/models/user_model.dart';

/// Persists the session on the device. The cached profile contains personal
/// data, so it lives in secure storage alongside the tokens.
class AuthLocalDataSource {
  const AuthLocalDataSource({
    required TokenStorage tokenStorage,
    required SecureStorageService secureStorage,
  }) : _tokens = tokenStorage,
       _secure = secureStorage;

  final TokenStorage _tokens;
  final SecureStorageService _secure;

  Future<bool> hasToken() => _tokens.hasSession();

  Future<String?> readRefreshToken() => _tokens.readRefreshToken();

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) =>
      _tokens.saveTokens(accessToken: accessToken, refreshToken: refreshToken);

  Future<UserModel?> readUser() async {
    final raw = await _secure.read(StorageKeys.cachedUser);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      await _secure.delete(StorageKeys.cachedUser);
      return null;
    }
  }

  Future<void> saveUser(UserModel user) =>
      _secure.write(StorageKeys.cachedUser, jsonEncode(user.toJson()));

  Future<void> clear() async {
    await _tokens.clear();
    await _secure.delete(StorageKeys.cachedUser);
  }
}
