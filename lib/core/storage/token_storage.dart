import 'secure_storage_service.dart';
import 'storage_keys.dart';

/// Owns the auth tokens. Keeps an in-memory copy so the network interceptor
/// does not hit platform storage on every request.
class TokenStorage {
  TokenStorage(this._secureStorage);

  final SecureStorageService _secureStorage;

  String? _accessToken;
  bool _loaded = false;

  Future<String?> readAccessToken() async {
    if (!_loaded) {
      _accessToken = await _secureStorage.read(StorageKeys.accessToken);
      _loaded = true;
    }
    return _accessToken;
  }

  Future<String?> readRefreshToken() =>
      _secureStorage.read(StorageKeys.refreshToken);

  Future<bool> hasSession() async => (await readAccessToken()) != null;

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _secureStorage.write(StorageKeys.accessToken, accessToken);
    if (refreshToken != null) {
      await _secureStorage.write(StorageKeys.refreshToken, refreshToken);
    }
    _accessToken = accessToken;
    _loaded = true;
  }

  Future<void> clear() async {
    await _secureStorage.delete(StorageKeys.accessToken);
    await _secureStorage.delete(StorageKeys.refreshToken);
    _accessToken = null;
    _loaded = true;
  }
}
