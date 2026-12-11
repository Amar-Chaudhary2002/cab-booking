import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/notification_usecases.dart';

part 'notifications_state.dart';

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required GetNotifications getNotifications,
    required MarkNotificationRead markNotificationRead,
    required MarkAllNotificationsRead markAllNotificationsRead,
  }) : _get = getNotifications,
       _markRead = markNotificationRead,
       _markAllRead = markAllNotificationsRead,
       super(const NotificationsState());

  final GetNotifications _get;
  final MarkNotificationRead _markRead;
  final MarkAllNotificationsRead _markAllRead;

  Future<void> loadIfNeeded() async {
    if (state.status == StateStatus.initial) await load();
  }

  /// First page. Keeps showing existing items while refreshing.
  Future<void> load() async {
    if (state.status == StateStatus.loading) return;
    if (state.items.isEmpty) {
      emit(state.copyWith(status: StateStatus.loading));
    }

    final result = await _get(1);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: state.items.isEmpty
              ? StateStatus.failure
              : StateStatus.success,
          failure: state.items.isEmpty ? failure : null,
          actionError: state.items.isEmpty ? null : failure.message,
        ),
      ),
      (page) => emit(
        NotificationsState(
          status: page.items.isEmpty ? StateStatus.empty : StateStatus.success,
          items: page.items,
          page: page.page,
          hasMore: page.hasMore,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));

    final result = await _get(state.page + 1);
    result.fold(
      (failure) => emit(
        state.copyWith(isLoadingMore: false, actionError: failure.message),
      ),
      (page) => emit(
        state.copyWith(
          items: [...state.items, ...page.items],
          page: page.page,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      ),
    );
  }

  /// Optimistic; reverts if the server call fails.
  Future<void> markAsRead(String id) async {
    final target = state.items.where((n) => n.id == id).firstOrNull;
    if (target == null || target.isRead) return;

    final previous = state.items;
    emit(state.copyWith(items: _replace(previous, target.markedRead())));

    final result = await _markRead(id);
    if (result.isErr) {
      emit(
        state.copyWith(
          items: previous,
          actionError: result.failureOrNull!.message,
        ),
      );
    }
  }

  Future<void> markAllAsRead() async {
    if (state.unreadCount == 0) return;
    final previous = state.items;
    emit(state.copyWith(items: previous.map((n) => n.markedRead()).toList()));

    final result = await _markAllRead();
    if (result.isErr) {
      emit(
        state.copyWith(
          items: previous,
          actionError: result.failureOrNull!.message,
        ),
      );
    }
  }

  void reset() => emit(const NotificationsState());

  static List<AppNotification> _replace(
    List<AppNotification> items,
    AppNotification updated,
  ) => [for (final n in items) n.id == updated.id ? updated : n];
}
