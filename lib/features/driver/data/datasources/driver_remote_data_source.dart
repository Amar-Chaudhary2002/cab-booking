import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/status_code.dart';
import '../../../../shared/models/driver_models.dart';
import '../models/driver_requests.dart';

/// Driver endpoints. Same contract as `AuthRemoteDataSource`: exact status
/// code checks, [ApiException]s rethrown, unreadable bodies turned into
/// [InvalidResponseException].
class DriverRemoteDataSource {
  const DriverRemoteDataSource(this._client);

  final ApiClient _client;

  /// `POST /drivers/register` (public) -> 201 Created.
  Future<DriverRegistrationResponse> register(
    DriverRegisterRequest request,
  ) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.driverRegister,
        data: request.toJson(),
        requiresAuth: false,
      );

      if (response.statusCode == StatusCode.ok ||
          response.statusCode == StatusCode.created) {
        return DriverRegistrationResponse.fromJson(response.data);
      }
      throw ApiException.unexpectedStatus(response.statusCode);
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      throw ApiException.invalidResponse(
        error,
        stackTrace,
        endpoint: ApiEndpoints.driverRegister,
      );
    }
  }

  /// `POST /drivers/me/documents` (multipart: `document_type`, `file`)
  /// -> 201 Created.
  Future<DriverDocumentModel> uploadDocument({
    required String documentType,
    required UploadFile file,
  }) async {
    try {
      final multipart = file.bytes != null
          ? MultipartFile.fromBytes(file.bytes!, filename: file.name)
          : await MultipartFile.fromFile(file.path!, filename: file.name);

      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.driverDocuments,
        data: FormData.fromMap({
          'document_type': documentType,
          'file': multipart,
        }),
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
        endpoint: ApiEndpoints.driverDocuments,
      );
    }
  }

  /// `POST /drivers/me/vehicles` -> 201 Created.
  Future<VehicleModel> registerVehicle(VehicleRegisterRequest request) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiEndpoints.driverVehicles,
        data: request.toJson(),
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
        endpoint: ApiEndpoints.driverVehicles,
      );
    }
  }
}
