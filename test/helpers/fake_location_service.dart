import 'package:ryvo_passenger/core/services/location_service.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';

/// Scriptable [LocationService]: no plugin, no platform channel.
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.status = LocationAccessStatus.granted,
    this.statusAfterRequest,
    this.position = const GeoPoint(12.9352, 77.6245),
    this.positionError,
  });

  LocationAccessStatus status;

  /// Status after the permission prompt; defaults to [status].
  LocationAccessStatus? statusAfterRequest;
  GeoPoint position;
  LocationServiceException? positionError;

  int requestCount = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<LocationAccessStatus> checkAccess() async => status;

  @override
  Future<LocationAccessStatus> requestAccess() async {
    requestCount++;
    status = statusAfterRequest ?? status;
    return status;
  }

  @override
  Future<GeoPoint> getCurrentPosition() async {
    if (positionError != null) throw positionError!;
    return position;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }
}
