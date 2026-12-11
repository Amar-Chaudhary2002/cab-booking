import '../../../../shared/entities/driver_account.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/entities/vehicle.dart';
import '../../data/models/driver_requests.dart';

abstract interface class DriverRepository {
  /// Creates the driver account (pending approval). Does not sign in.
  Future<DriverAccount> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  });

  Future<DriverDocument> uploadDocument({
    required String documentType,
    required UploadFile file,
  });

  Future<Vehicle> registerVehicle({
    required int categoryId,
    required String registrationNumber,
    required String make,
    required String model,
    required String color,
  });
}
