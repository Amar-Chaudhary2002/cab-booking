import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/ride.dart';
import '../../domain/usecases/ride_usecases.dart';

part 'ride_details_state.dart';

class RideDetailsCubit extends Cubit<RideDetailsState> {
  RideDetailsCubit({
    required this._getRide,
    required this._rateRide,
    required this.rideId,
  }) : super(const RideDetailsState());

  final GetRide _getRide;
  final RateRide _rateRide;
  final String rideId;

  Future<void> load() async {
    emit(RideDetailsState(ride: state.ride));
    final result = await _getRide(rideId);
    if (isClosed) return;
    result.fold(
      (failure) =>
          emit(RideDetailsState(status: StateStatus.failure, failure: failure)),
      (ride) => emit(RideDetailsState(status: StateStatus.success, ride: ride)),
    );
  }

  /// Returns the failure, if any.
  Future<Failure?> rate(int rating, {String? comment}) async {
    if (state.ride == null || state.isRating) return null;
    emit(
      RideDetailsState(status: state.status, ride: state.ride, isRating: true),
    );
    final result = await _rateRide(
      RateRideParams(rideId: rideId, rating: rating, comment: comment),
    );
    switch (result) {
      case Ok(value: final ride):
        emit(RideDetailsState(status: StateStatus.success, ride: ride));
        return null;
      case Err(:final failure):
        emit(RideDetailsState(status: state.status, ride: state.ride));
        return failure;
    }
  }
}
