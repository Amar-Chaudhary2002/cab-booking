part of 'admin_vehicles_cubit.dart';

class AdminVehiclesState extends Equatable {
  const AdminVehiclesState({
    this.status = StateStatus.initial,
    this.filter = VehicleFilter.inactive,
    this.items = const [],
    this.processingIds = const {},
    this.failure,
  });

  final StateStatus status;
  final VehicleFilter filter;
  final List<Vehicle> items;

  /// Items with an approve/reject request in flight.
  final Set<int> processingIds;

  /// Why the list failed to load (keeps `statusCode`, e.g. 403).
  final Failure? failure;

  String? get errorMessage => failure?.message;

  /// [failure] is cleared unless passed.
  AdminVehiclesState copyWith({
    StateStatus? status,
    VehicleFilter? filter,
    List<Vehicle>? items,
    Set<int>? processingIds,
    Failure? failure,
  }) => AdminVehiclesState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    items: items ?? this.items,
    processingIds: processingIds ?? this.processingIds,
    failure: failure,
  );

  @override
  List<Object?> get props => [status, filter, items, processingIds, failure];
}

/// `GET /admin/vehicles?is_active=` filter.
enum VehicleFilter {
  inactive(false, 'Awaiting approval'),
  active(true, 'Active'),
  all(null, 'All');

  const VehicleFilter(this.isActive, this.label);

  final bool? isActive;
  final String label;

  bool matches(Vehicle vehicle) =>
      isActive == null || vehicle.isActive == isActive;
}
