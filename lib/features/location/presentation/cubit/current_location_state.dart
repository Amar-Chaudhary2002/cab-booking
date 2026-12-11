part of 'current_location_cubit.dart';

enum CurrentLocationStatus {
  initial,
  locating,
  located,
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  unavailable,
}

class CurrentLocationState extends Equatable {
  const CurrentLocationState({
    this.status = CurrentLocationStatus.initial,
    this.position = LocationDefaults.fallbackCenter,
    this.address,
    this.message,
  });

  final CurrentLocationStatus status;

  /// Always set: the device position, or the fallback centre.
  final GeoPoint position;

  /// Address of [position]; used as the default pickup.
  final Place? address;

  /// User-facing explanation when location is unavailable.
  final String? message;

  bool get isApproximate => status != CurrentLocationStatus.located;
  bool get isLocating => status == CurrentLocationStatus.locating;
  bool get needsAttention =>
      status == CurrentLocationStatus.permissionDenied ||
      status == CurrentLocationStatus.permissionPermanentlyDenied ||
      status == CurrentLocationStatus.serviceDisabled ||
      status == CurrentLocationStatus.unavailable;

  @override
  List<Object?> get props => [status, position, address, message];
}
