part of 'admin_drivers_cubit.dart';

class AdminDriversState extends Equatable {
  const AdminDriversState({
    this.status = StateStatus.initial,
    this.filter = ReviewStatus.pending,
    this.items = const [],
    this.processingIds = const {},
    this.failure,
  });

  final StateStatus status;
  final ReviewStatus filter;
  final List<DriverAccount> items;

  /// Items with an approve/reject request in flight.
  final Set<int> processingIds;

  /// Why the list failed to load (keeps `statusCode`, e.g. 403).
  final Failure? failure;

  String? get errorMessage => failure?.message;

  /// [failure] is cleared unless passed.
  AdminDriversState copyWith({
    StateStatus? status,
    ReviewStatus? filter,
    List<DriverAccount>? items,
    Set<int>? processingIds,
    Failure? failure,
  }) => AdminDriversState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    items: items ?? this.items,
    processingIds: processingIds ?? this.processingIds,
    failure: failure,
  );

  @override
  List<Object?> get props => [status, filter, items, processingIds, failure];
}
