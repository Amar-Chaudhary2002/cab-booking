import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../domain/usecases/location_usecases.dart';

part 'places_state.dart';

/// The signed-in user's saved and recent places, shared by home and search.
class PlacesCubit extends Cubit<PlacesState> {
  PlacesCubit({
    required GetSavedPlaces getSavedPlaces,
    required GetRecentPlaces getRecentPlaces,
    required SavePlace savePlace,
    required DeleteSavedPlace deleteSavedPlace,
  }) : _getSaved = getSavedPlaces,
       _getRecent = getRecentPlaces,
       _save = savePlace,
       _delete = deleteSavedPlace,
       super(const PlacesState());

  final GetSavedPlaces _getSaved;
  final GetRecentPlaces _getRecent;
  final SavePlace _save;
  final DeleteSavedPlace _delete;

  Future<void> loadIfNeeded() async {
    if (state.status == StateStatus.initial) await load();
  }

  Future<void> load() async {
    if (state.status == StateStatus.loading) return;
    emit(state.copyWith(status: StateStatus.loading));

    final results = await Future.wait([_getSaved(), _getRecent()]);
    final saved = results[0] as List<SavedPlace>;
    final recent = results[1] as List<Place>;

    // Saved places are essential; a failed recents call just shows none.
    switch (saved) {
      case Err(:final failure):
        emit(state.copyWith(status: StateStatus.failure, failure: failure));
      case Ok(value: final places):
        emit(
          PlacesState(
            status: StateStatus.success,
            saved: places,
            recent: recent.valueOrNull ?? const [],
          ),
        );
    }
  }

  /// Returns the failure, if any, so the caller can show it inline.
  Future<Failure?> savePlace({
    required SavedPlaceType type,
    required Place place,
    String? label,
  }) async {
    final result = await _save(
      SavePlaceParams(type: type, place: place, label: label),
    );
    switch (result) {
      case Err(:final failure):
        return failure;
      case Ok(value: final savedPlace):
        final others = state.saved.where(
          (p) =>
              p.id != savedPlace.id &&
              (savedPlace.type == SavedPlaceType.other ||
                  p.type != savedPlace.type),
        );
        final updated = [...others, savedPlace]
          ..sort((a, b) => a.type.index.compareTo(b.type.index));
        emit(state.copyWith(status: StateStatus.success, saved: updated));
        return null;
    }
  }

  Future<Failure?> deletePlace(String id) async {
    final previous = state.saved;
    // Optimistic removal, restored if the server refuses.
    emit(state.copyWith(saved: previous.where((p) => p.id != id).toList()));
    final result = await _delete(id);
    final failure = result.failureOrNull;
    if (failure != null) emit(state.copyWith(saved: previous));
    return failure;
  }

  void reset() => emit(const PlacesState());
}
