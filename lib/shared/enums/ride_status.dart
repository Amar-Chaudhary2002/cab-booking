/// Ride lifecycle. Allowed transitions are enforced in the ride domain layer.
///
/// REQUESTED → SEARCHING → DRIVER_ASSIGNED → DRIVER_ARRIVING →
/// DRIVER_ARRIVED → RIDE_STARTED → RIDE_COMPLETED,
/// plus RIDE_CANCELLED and DRIVER_NOT_FOUND.
enum RideStatus {
  requested,
  searching,
  driverAssigned,
  driverArriving,
  driverArrived,
  rideStarted,
  rideCompleted,
  rideCancelled,
  driverNotFound;

  bool get isTerminal =>
      this == rideCompleted || this == rideCancelled || this == driverNotFound;

  bool get isActive => !isTerminal;

  /// A driver is attached to the ride.
  bool get hasDriver =>
      this == driverAssigned ||
      this == driverArriving ||
      this == driverArrived ||
      this == rideStarted ||
      this == rideCompleted;

  /// Passengers may cancel until the trip has started.
  bool get isCancellable =>
      this == requested ||
      this == searching ||
      this == driverAssigned ||
      this == driverArriving ||
      this == driverArrived;
}
