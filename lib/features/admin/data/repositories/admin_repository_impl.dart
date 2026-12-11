import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/entities/driver_account.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/entities/vehicle.dart';
import '../../../../shared/enums/review_status.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<List<DriverAccount>> getDrivers(ReviewStatus status) =>
      guardApiCall(() async {
        final models = await _remote.getDrivers(status);
        return [for (final m in models) m.toEntity()];
      });

  @override
  Future<DriverAccount> setDriverApproval(
    int driverId, {
    required bool approved,
  }) => guardApiCall(
    () async => (await _remote.setDriverApproval(
      driverId,
      approved: approved,
    )).toEntity(),
  );

  @override
  Future<List<DriverDocument>> getDocuments(ReviewStatus status) =>
      guardApiCall(() async {
        final models = await _remote.getDocuments(status);
        return [for (final m in models) m.toEntity()];
      });

  @override
  Future<DriverDocument> setDocumentVerification(
    int documentId, {
    required bool approved,
  }) => guardApiCall(
    () async => (await _remote.setDocumentVerification(
      documentId,
      approved: approved,
    )).toEntity(),
  );

  @override
  Future<List<Vehicle>> getVehicles({bool? isActive}) => guardApiCall(() async {
    final models = await _remote.getVehicles(isActive: isActive);
    return [for (final m in models) m.toEntity()];
  });

  @override
  Future<Vehicle> setVehicleApproval(int vehicleId, {required bool isActive}) =>
      guardApiCall(
        () async => (await _remote.setVehicleApproval(
          vehicleId,
          isActive: isActive,
        )).toEntity(),
      );
}
