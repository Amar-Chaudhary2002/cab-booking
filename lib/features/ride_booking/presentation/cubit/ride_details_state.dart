part of 'ride_details_cubit.dart';

class RideDetailsState extends Equatable {
  const RideDetailsState({
    this.status = StateStatus.loading,
    this.ride,
    this.failure,
    this.isRating = false,
  });

  final StateStatus status;
  final Ride? ride;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;
  final bool isRating;

  @override
  List<Object?> get props => [status, ride, failure, isRating];
}
