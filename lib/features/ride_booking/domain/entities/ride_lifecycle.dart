import '../../../../shared/enums/ride_status.dart';

/// Allowed ride status transitions.
///
/// REQUESTED → SEARCHING → DRIVER_ASSIGNED → DRIVER_ARRIVING →
/// DRIVER_ARRIVED → RIDE_STARTED → RIDE_COMPLETED, plus RIDE_CANCELLED
/// (until the trip starts) and DRIVER_NOT_FOUND (while searching).
///
/// Status is observed by polling, so intermediate states can be skipped:
/// any forward move along the main path is valid. Terminal states never
/// change, and nothing moves backwards.
abstract final class RideLifecycle {
  static const List<RideStatus> mainPath = [
    RideStatus.requested,
    RideStatus.searching,
    RideStatus.driverAssigned,
    RideStatus.driverArriving,
    RideStatus.driverArrived,
    RideStatus.rideStarted,
    RideStatus.rideCompleted,
  ];

  static bool canTransition(RideStatus from, RideStatus to) {
    if (from == to) return true;
    if (from.isTerminal) return false;
    return switch (to) {
      RideStatus.rideCancelled => from.isCancellable,
      RideStatus.driverNotFound =>
        from == RideStatus.requested || from == RideStatus.searching,
      _ => mainPath.indexOf(to) > mainPath.indexOf(from),
    };
  }
}
