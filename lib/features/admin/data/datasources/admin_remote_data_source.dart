import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/status_code.dart';
import '../../../../shared/enums/review_status.dart';
import '../../../../shared/models/driver_models.dart';

/// Admin endpoints (admin token required; others get 403). Same contract as
/// `AuthRemoteDataSource`: exact status code checks, [ApiException]s
/// rethrown, unreadable bodies turned into [InvalidResponseException].
class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._client);

  final ApiClient _client;

  /// `GET /admin/drivers?approval_status=` -> 200 OK.
  Future<List<DriverAccountModel>> getDrivers(ReviewStatus status) async {
    try {
      final response = await _client.get<List<dynamic>>(
        ApiEndpoints.adminDrivers,
        query: {'approval_status': status.value},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return parseList(response.data, DriverAccountModel.fromJson);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminDrivers,
      );
    }
  }

  /// `PATCH /admin/drivers/{id}/approval` -> 200 OK.
  Future<DriverAccountModel> setDriverApproval(
    int driverId, {
    required bool approved,
  }) async {
    try {
      final response = await _client.patch<Map<String, dynamic>>(
        ApiEndpoints.adminDriverApproval(driverId),
        data: {'approval_status': _decision(approved)},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return DriverAccountModel.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminDriverApproval(driverId),
      );
    }
  }

  /// `GET /admin/documents?verification_status=` -> 200 OK.
  Future<List<DriverDocumentModel>> getDocuments(ReviewStatus status) async {
    try {
      final response = await _client.get<List<dynamic>>(
        ApiEndpoints.adminDocuments,
        query: {'verification_status': status.value},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return parseList(response.data, DriverDocumentModel.fromJson);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminDocuments,
      );
    }
  }

  /// `PATCH /admin/documents/{id}/verification` -> 200 OK.
  Future<DriverDocumentModel> setDocumentVerification(
    int documentId, {
    required bool approved,
  }) async {
    try {
      final response = await _client.patch<Map<String, dynamic>>(
        ApiEndpoints.adminDocumentVerification(documentId),
        data: {'verification_status': _decision(approved)},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return DriverDocumentModel.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminDocumentVerification(documentId),
      );
    }
  }

  /// `GET /admin/vehicles?is_active=` -> 200 OK. Null [isActive] lists all.
  Future<List<VehicleModel>> getVehicles({bool? isActive}) async {
    try {
      final response = await _client.get<List<dynamic>>(
        ApiEndpoints.adminVehicles,
        query: {'is_active': ?isActive},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return parseList(response.data, VehicleModel.fromJson);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminVehicles,
      );
    }
  }

  /// `PATCH /admin/vehicles/{id}/approval` -> 200 OK.
  Future<VehicleModel> setVehicleApproval(
    int vehicleId, {
    required bool isActive,
  }) async {
    try {
      final response = await _client.patch<Map<String, dynamic>>(
        ApiEndpoints.adminVehicleApproval(vehicleId),
        data: {'is_active': isActive},
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return VehicleModel.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.adminVehicleApproval(vehicleId),
      );
    }
  }

  static String _decision(bool approved) =>
      approved ? ReviewStatus.approved.value : ReviewStatus.rejected.value;
}
