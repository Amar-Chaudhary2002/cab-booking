import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/ride.dart';
import '../../domain/entities/ride_page.dart';
import '../../domain/usecases/ride_usecases.dart';

part 'ride_history_state.dart';

/// One tab of ride history (completed or cancelled).
class RideHistoryCubit extends Cubit<RideHistoryState> {
  RideHistoryCubit({required this._getHistory, required this.filter})
    : super(const RideHistoryState());

  final GetRideHistory _getHistory;
  final RideHistoryFilter filter;

  Future<void> load() async {
    if (state.rides.isEmpty) {
      emit(const RideHistoryState(status: StateStatus.loading));
    }
    final result = await _getHistory(RideHistoryParams(filter));
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.rides.isEmpty
            ? RideHistoryState(status: StateStatus.failure, failure: failure)
            : RideHistoryState(
                status: StateStatus.success,
                rides: state.rides,
                page: state.page,
                hasMore: state.hasMore,
                loadMoreError: failure.message,
              ),
      ),
      (page) => emit(
        RideHistoryState(
          status: page.items.isEmpty ? StateStatus.empty : StateStatus.success,
          rides: page.items,
          page: page.page,
          hasMore: page.hasMore,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(
      RideHistoryState(
        status: state.status,
        rides: state.rides,
        page: state.page,
        hasMore: state.hasMore,
        isLoadingMore: true,
      ),
    );
    final result = await _getHistory(
      RideHistoryParams(filter, page: state.page + 1),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        RideHistoryState(
          status: state.status,
          rides: state.rides,
          page: state.page,
          hasMore: state.hasMore,
          loadMoreError: failure.message,
        ),
      ),
      (page) => emit(
        RideHistoryState(
          status: StateStatus.success,
          rides: [...state.rides, ...page.items],
          page: page.page,
          hasMore: page.hasMore,
        ),
      ),
    );
  }
}
