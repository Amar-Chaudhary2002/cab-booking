import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/ride_category.dart';

part 'trip_planner_state.dart';

/// The trip being planned (pickup → destination). Shared by home, location
/// search and, from Phase 3, ride booking.
class TripPlannerCubit extends Cubit<TripPlannerState> {
  TripPlannerCubit() : super(const TripPlannerState());

  /// Follows the device location unless the user picked a pickup manually.
  void currentLocationResolved(Place place) {
    if (!state.pickupIsCurrentLocation && state.pickup != null) return;
    emit(state.copyWith(pickup: place, pickupIsCurrentLocation: true));
  }

  void setPickup(Place place, {bool isCurrentLocation = false}) => emit(
    state.copyWith(pickup: place, pickupIsCurrentLocation: isCurrentLocation),
  );

  void setDestination(Place place) => emit(state.copyWith(destination: place));

  void preferCategory(RideCategory? category) => emit(
    state.copyWith(
      preferredCategory: category,
      clearCategory: category == null,
    ),
  );

  void swap() {
    final pickup = state.pickup;
    final destination = state.destination;
    if (pickup == null || destination == null) return;
    emit(
      TripPlannerState(
        pickup: destination,
        destination: pickup,
        pickupIsCurrentLocation: false,
        preferredCategory: state.preferredCategory,
      ),
    );
  }

  void clearDestination() =>
      emit(state.copyWith(clearDestination: true, clearCategory: true));

  void reset() => emit(const TripPlannerState());
}
