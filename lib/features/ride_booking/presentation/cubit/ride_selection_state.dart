part of 'ride_selection_cubit.dart';

class RideSelectionState extends Equatable {
  const RideSelectionState({
    this.status = StateStatus.loading,
    this.estimate,
    this.selected,
    this.nearbyDrivers = const [],
    this.failure,
  });

  final StateStatus status;
  final FareEstimate? estimate;
  final RideCategory? selected;
  final List<NearbyDriver> nearbyDrivers;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  RideOption? get selectedOption =>
      selected == null ? null : estimate?.option(selected!);

  RideSelectionState copyWith({
    StateStatus? status,
    FareEstimate? estimate,
    RideCategory? selected,
    List<NearbyDriver>? nearbyDrivers,
    Failure? failure,
  }) {
    return RideSelectionState(
      status: status ?? this.status,
      estimate: estimate ?? this.estimate,
      selected: selected ?? this.selected,
      nearbyDrivers: nearbyDrivers ?? this.nearbyDrivers,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    estimate,
    selected,
    nearbyDrivers,
    failure,
  ];
}
