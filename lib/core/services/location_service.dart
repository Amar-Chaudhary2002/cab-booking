import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../shared/entities/geo_point.dart';
import '../../shared/enums/location_access_status.dart';
import '../error/failures.dart';

export '../../shared/enums/location_access_status.dart';

/// Thrown by [LocationService] implementations; converted to [Failure]s by
/// repositories through [LocationServiceException.toFailure].
sealed class LocationServiceException implements Exception {
  const LocationServiceException();

  Failure toFailure() => switch (this) {
    LocationPermissionException(:final permanentlyDenied) =>
      LocationPermissionFailure(permanentlyDenied: permanentlyDenied),
    LocationDisabledException() => const LocationServiceDisabledFailure(),
    LocationUnavailableException() => const UnexpectedFailure(
      "We couldn't determine your location. Please try again or enter your pickup manually.",
    ),
  };
}

final class LocationPermissionException extends LocationServiceException {
  const LocationPermissionException({this.permanentlyDenied = false});

  final bool permanentlyDenied;
}

final class LocationDisabledException extends LocationServiceException {
  const LocationDisabledException();
}

final class LocationUnavailableException extends LocationServiceException {
  const LocationUnavailableException();
}

/// Device location abstraction. Keeps the geolocator plugin out of the
/// domain and presentation layers and lets tests substitute a fake.
abstract interface class LocationService {
  Future<LocationAccessStatus> checkAccess();

  /// Shows the OS permission prompt when allowed to.
  Future<LocationAccessStatus> requestAccess();

  /// Throws a [LocationServiceException] when access is missing or the fix
  /// cannot be obtained.
  Future<GeoPoint> getCurrentPosition();

  Future<bool> openAppSettings();

  Future<bool> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  static const Duration _fixTimeout = Duration(seconds: 12);

  @override
  Future<LocationAccessStatus> checkAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccessStatus.serviceDisabled;
    }
    return _map(await Geolocator.checkPermission());
  }

  @override
  Future<LocationAccessStatus> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccessStatus.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return _map(permission);
  }

  @override
  Future<GeoPoint> getCurrentPosition() async {
    final status = await checkAccess();
    switch (status) {
      case LocationAccessStatus.serviceDisabled:
        throw const LocationDisabledException();
      case LocationAccessStatus.denied:
        throw const LocationPermissionException();
      case LocationAccessStatus.permanentlyDenied:
        throw const LocationPermissionException(permanentlyDenied: true);
      case LocationAccessStatus.granted:
        break;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: _fixTimeout),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on TimeoutException {
      throw const LocationUnavailableException();
    } on LocationServiceDisabledException {
      throw const LocationDisabledException();
    } on PermissionDeniedException {
      throw const LocationPermissionException();
    } on Object {
      throw const LocationUnavailableException();
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  static LocationAccessStatus _map(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccessStatus.granted,
      LocationPermission.deniedForever =>
        LocationAccessStatus.permanentlyDenied,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationAccessStatus.denied,
    };
  }
}
