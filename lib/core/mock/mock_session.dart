import 'dart:convert';

import '../network/api_exception.dart';
import '../storage/token_storage.dart';

/// Values that only exist in the in-app mock backend.
abstract final class MockAuthConstants {
  /// Seeded account with sample history in the mock backend.
  static const String demoUserId = 'usr_demo';
}

/// Lets the mock backends (rides, wallet, places, ...) know who is signed in,
/// the way a real server reads the `Authorization` header: from the `sub`
/// claim of the stored access token.
///
/// Used only by features whose real API is not integrated yet.
class MockSession {
  const MockSession(this._tokenStorage);

  final TokenStorage _tokenStorage;

  /// Throws [UnauthorizedException] when no usable token is stored.
  Future<String> requireUserId() async {
    final token = await _tokenStorage.readAccessToken();
    final userId = token == null ? null : subjectOf(token);
    if (userId == null) throw const UnauthorizedException();
    return userId;
  }

  /// The `sub` claim of a JWT, or null when [token] is not a readable JWT.
  /// The signature is not checked: that is the server's job.
  static String? subjectOf(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final sub = (jsonDecode(payload) as Map<String, dynamic>)['sub'];
      return sub?.toString();
    } on Object {
      return null;
    }
  }
}
