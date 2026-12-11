part of 'location_search_cubit.dart';

class LocationSearchState extends Equatable {
  const LocationSearchState({
    this.query = '',
    this.status = StateStatus.initial,
    this.results = const [],
    this.failure,
  });

  final String query;
  final StateStatus status;
  final List<Place> results;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  bool get hasQuery => query.trim().length >= SearchPlaces.minQueryLength;

  @override
  List<Object?> get props => [query, status, results, failure];
}
