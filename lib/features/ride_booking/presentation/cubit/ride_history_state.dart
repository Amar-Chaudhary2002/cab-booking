part of 'ride_history_cubit.dart';

class RideHistoryState extends Equatable {
  const RideHistoryState({
    this.status = StateStatus.initial,
    this.rides = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
    this.loadMoreError,
  });

  final StateStatus status;
  final List<Ride> rides;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;
  final String? loadMoreError;

  @override
  List<Object?> get props => [
    status,
    rides,
    page,
    hasMore,
    isLoadingMore,
    failure,
    loadMoreError,
  ];
}
