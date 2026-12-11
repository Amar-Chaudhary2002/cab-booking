import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/entities/driver_account.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';
import '../datasources/driver_remote_data_source.dart';
import '../models/driver_requests.dart';

class DriverRepositoryImpl implements DriverRepository {
  const DriverRepositoryImpl(this._remote);

  final DriverRemoteDataSource _remote;

  @override
  Future<DriverAccount> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  }) => guardApiCall(() async {
    final response = await _remote.register(
      DriverRegisterRequest(
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        password: password,
        licenseNumber: licenseNumber.trim().toUpperCase(),
      ),
    );
    return response.driver.toEntity();
  });

  @override
  Future<DriverDocument> uploadDocument({
    required String documentType,
    required UploadFile file,
  }) => guardApiCall(() async {
    final model = await _remote.uploadDocument(
      documentType: documentType,
      file: file,
    );
    return model.toEntity();
  });

  @override
  Future<Vehicle> registerVehicle({
    required int categoryId,
    required String registrationNumber,
    required String make,
    required String model,
    required String color,
  }) => guardApiCall(() async {
    final vehicle = await _remote.registerVehicle(
      VehicleRegisterRequest(
        categoryId: categoryId,
        registrationNumber: registrationNumber.trim().toUpperCase(),
        make: make.trim(),
        model: model.trim(),
        color: color.trim(),
      ),
    );
    return vehicle.toEntity();
  });
}
