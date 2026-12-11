part of 'admin_documents_cubit.dart';

class AdminDocumentsState extends Equatable {
  const AdminDocumentsState({
    this.status = StateStatus.initial,
    this.filter = ReviewStatus.pending,
    this.items = const [],
    this.processingIds = const {},
    this.failure,
  });

  final StateStatus status;
  final ReviewStatus filter;
  final List<DriverDocument> items;

  /// Items with an approve/reject request in flight.
  final Set<int> processingIds;

  /// Why the list failed to load (keeps `statusCode`, e.g. 403).
  final Failure? failure;

  String? get errorMessage => failure?.message;

  /// [failure] is cleared unless passed.
  AdminDocumentsState copyWith({
    StateStatus? status,
    ReviewStatus? filter,
    List<DriverDocument>? items,
    Set<int>? processingIds,
    Failure? failure,
  }) => AdminDocumentsState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    items: items ?? this.items,
    processingIds: processingIds ?? this.processingIds,
    failure: failure,
  );

  @override
  List<Object?> get props => [status, filter, items, processingIds, failure];
}
