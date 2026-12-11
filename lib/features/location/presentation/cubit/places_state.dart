part of 'places_cubit.dart';

class PlacesState extends Equatable {
  const PlacesState({
    this.status = StateStatus.initial,
    this.saved = const [],
    this.recent = const [],
    this.failure,
  });

  final StateStatus status;
  final List<SavedPlace> saved;
  final List<Place> recent;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  SavedPlace? get home =>
      saved.where((p) => p.type == SavedPlaceType.home).firstOrNull;
  SavedPlace? get work =>
      saved.where((p) => p.type == SavedPlaceType.work).firstOrNull;
  List<SavedPlace> get others =>
      saved.where((p) => p.type == SavedPlaceType.other).toList();

  bool get isEmpty => saved.isEmpty && recent.isEmpty;

  PlacesState copyWith({
    StateStatus? status,
    List<SavedPlace>? saved,
    List<Place>? recent,
    Failure? failure,
  }) {
    return PlacesState(
      status: status ?? this.status,
      saved: saved ?? this.saved,
      recent: recent ?? this.recent,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [status, saved, recent, failure];
}
