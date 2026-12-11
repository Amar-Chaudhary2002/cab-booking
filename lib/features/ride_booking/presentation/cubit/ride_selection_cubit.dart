import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../driver_tracking/domain/entities/ride_tracking.dart';
import '../../../driver_tracking/domain/usecases/tracking_usecases.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/usecases/ride_usecases.dart';

part 'ride_selection_state.dart';

/// Prices every ride type for the planned trip and tracks the chosen one.
class RideSelectionCubit extends Cubit<RideSelectionState> {
  RideSelectionCubit({
    required this._estimateFare,
    required this._getNearbyDrivers,
  }) : super(const RideSelectionState());

  final EstimateFare _estimateFare;
  final GetNearbyDrivers _getNearbyDrivers;
  Place? _pickup;
  Place? _destination;
  RideCategory? _preferred;

  Future<void> load({
    required Place pickup,
    required Place destination,
    RideCategory? preferred,
  }) async {
    _pickup = pickup;
    _destination = destination;
    _preferred = preferred ?? state.selected;
    emit(state.copyWith(status: StateStatus.loading));

    final (estimate, drivers) = await (
      _estimateFare(
        EstimateFareParams(pickup: pickup, destination: destination),
      ),
      _getNearbyDrivers(NearbyDriversParams(pickup.location)),
    ).wait;
    if (isClosed) return;

    switch (estimate) {
      case Err(:final failure):
        emit(state.copyWith(status: StateStatus.failure, failure: failure));
      case Ok(value: final fare):
        final preferred = _preferred == null ? null : fare.option(_preferred!);
        final selected = preferred != null && preferred.available
            ? preferred
            : fare.recommended;
        emit(
          RideSelectionState(
            status: StateStatus.success,
            estimate: fare,
            selected: selected?.category,
            // Nearby cars are decoration: a failure just shows none.
            nearbyDrivers: drivers.valueOrNull ?? const [],
          ),
        );
    }
  }

  Future<void> refresh() async {
    if (_pickup == null || _destination == null) return;
    await load(pickup: _pickup!, destination: _destination!);
  }

  void select(RideCategory category) {
    final option = state.estimate?.option(category);
    if (option == null || !option.available) return;
    emit(state.copyWith(selected: category));
  }
}
