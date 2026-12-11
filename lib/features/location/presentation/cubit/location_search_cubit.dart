import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/debouncer.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../domain/usecases/location_usecases.dart';

part 'location_search_state.dart';

/// Debounced place autocomplete. Stale responses (for an older query) are
/// dropped so results never flicker back.
class LocationSearchCubit extends Cubit<LocationSearchState> {
  LocationSearchCubit({
    required this._searchPlaces,
    required this._near,
    Duration debounce = const Duration(milliseconds: 350),
  }) : _debouncer = Debouncer(debounce),
       super(const LocationSearchState());

  final SearchPlaces _searchPlaces;
  final GeoPoint? Function() _near;
  final Debouncer _debouncer;
  int _requestId = 0;

  void queryChanged(String query) {
    if (query == state.query) return;
    if (query.trim().length < SearchPlaces.minQueryLength) {
      _debouncer.cancel();
      _requestId++;
      emit(LocationSearchState(query: query));
      return;
    }
    emit(
      LocationSearchState(
        query: query,
        status: StateStatus.loading,
        results: state.results,
      ),
    );
    _debouncer.run(() => _search(query));
  }

  Future<void> retry() => _search(state.query);

  void clear() => queryChanged('');

  Future<void> _search(String query) async {
    final requestId = ++_requestId;
    if (state.status != StateStatus.loading) {
      emit(LocationSearchState(query: query, status: StateStatus.loading));
    }

    final result = await _searchPlaces(
      SearchPlacesParams(query, near: _near()),
    );
    if (isClosed || requestId != _requestId) return;

    result.fold(
      (failure) => emit(
        LocationSearchState(
          query: query,
          status: StateStatus.failure,
          failure: failure,
        ),
      ),
      (places) => emit(
        LocationSearchState(
          query: query,
          status: places.isEmpty ? StateStatus.empty : StateStatus.success,
          results: places,
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _debouncer.dispose();
    return super.close();
  }
}
