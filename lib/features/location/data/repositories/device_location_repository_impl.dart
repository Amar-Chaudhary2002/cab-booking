import '../../../../core/error/failures.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../domain/repositories/device_location_repository.dart';

class DeviceLocationRepositoryImpl implements DeviceLocationRepository {
  const DeviceLocationRepositoryImpl(this._service);

  final LocationService _service;

  @override
  Future<LocationAccessStatus> checkAccess() =>
      _guardStatus(_service.checkAccess);

  @override
  Future<LocationAccessStatus> requestAccess() =>
      _guardStatus(_service.requestAccess);

  @override
  Future<GeoPoint> getCurrentPosition() async {
    try {
      return await _service.getCurrentPosition();
    } on LocationServiceException catch (e) {
      throw e.toFailure();
    } on Object {
      throw const UnexpectedFailure("We couldn't determine your location.");
    }
  }

  @override
  Future<bool> openAppSettings() => _service.openAppSettings();

  @override
  Future<bool> openLocationSettings() => _service.openLocationSettings();

  /// Platform channel errors (e.g. unsupported platform) count as denied.
  static Future<LocationAccessStatus> _guardStatus(
    Future<LocationAccessStatus> Function() call,
  ) async {
    try {
      return await call();
    } on Object {
      return LocationAccessStatus.denied;
    }
  }
}
