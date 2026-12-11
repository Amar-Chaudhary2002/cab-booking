import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/status_code.dart';
import '../../../../shared/models/user_model.dart';
import '../models/auth_models.dart';

/// Auth endpoints. Every method:
/// * returns the model when the status code is the one the API promises;
/// * rethrows [ApiException]s (4xx/5xx/offline, they keep the status code);
/// * turns a body that does not match the model into an
///   [InvalidResponseException] instead of crashing.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._client);

  final ApiClient _client;

  /// `POST /auth/register` -> 201 Created with the new user (no tokens).
  Future<UserModel> register(RegisterRequest request) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.register,
        data: request.toJson(),
        requiresAuth: false,
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return UserModel.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.register,
      );
    }
  }

  /// `POST /auth/login` -> 200 OK with tokens and the user.
  Future<LoginResponse> login(LoginRequest request) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: request.toJson(),
        requiresAuth: false,
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return LoginResponse.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.login,
      );
    }
  }

  /// `POST /auth/logout` (bearer token required) -> 200 OK. Revokes
  /// [refreshToken] on the server.
  Future<void> logout(String refreshToken) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.logout,
        data: {'refresh_token': refreshToken},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return;
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.logout,
      );
    }
  }
}
