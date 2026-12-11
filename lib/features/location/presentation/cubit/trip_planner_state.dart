part of 'trip_planner_cubit.dart';

class TripPlannerState extends Equatable {
  const TripPlannerState({
    this.pickup,
    this.destination,
    this.pickupIsCurrentLocation = true,
    this.preferredCategory,
  });

  final Place? pickup;
  final Place? destination;

  /// True while pickup follows the device location automatically.
  final bool pickupIsCurrentLocation;

  /// Category chosen from a home shortcut, pre-selected when choosing a ride.
  final RideCategory? preferredCategory;

  bool get isReady =>
      pickup != null && destination != null && pickup!.id != destination!.id;

  /// Straight-line distance, a rough indication until a route is estimated.
  double? get straightLineKm =>
      isReady ? pickup!.location.distanceKmTo(destination!.location) : null;

  TripPlannerState copyWith({
    Place? pickup,
    Place? destination,
    bool? pickupIsCurrentLocation,
    RideCategory? preferredCategory,
    bool clearDestination = false,
    bool clearCategory = false,
  }) {
    return TripPlannerState(
      pickup: pickup ?? this.pickup,
      destination: clearDestination ? null : destination ?? this.destination,
      pickupIsCurrentLocation:
          pickupIsCurrentLocation ?? this.pickupIsCurrentLocation,
      preferredCategory: clearCategory
          ? null
          : preferredCategory ?? this.preferredCategory,
    );
  }

  @override
  List<Object?> get props => [
    pickup,
    destination,
    pickupIsCurrentLocation,
    preferredCategory,
  ];
}
