import '../../../../shared/entities/driver_account.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/entities/vehicle.dart';
import '../../../../shared/enums/review_status.dart';

abstract interface class AdminRepository {
  Future<List<DriverAccount>> getDrivers(ReviewStatus status);
  Future<DriverAccount> setDriverApproval(
    int driverId, {
    required bool approved,
  });

  Future<List<DriverDocument>> getDocuments(ReviewStatus status);
  Future<DriverDocument> setDocumentVerification(
    int documentId, {
    required bool approved,
  });

  Future<List<Vehicle>> getVehicles({bool? isActive});
  Future<Vehicle> setVehicleApproval(int vehicleId, {required bool isActive});
}
