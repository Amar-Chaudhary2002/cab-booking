import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/location_access_status.dart';

/// The phone's own position and permission state.
abstract interface class DeviceLocationRepository {
  Future<LocationAccessStatus> checkAccess();

  Future<LocationAccessStatus> requestAccess();

  /// Fails with a location failure when access is missing or no fix is
  /// available.
  Future<GeoPoint> getCurrentPosition();

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}
