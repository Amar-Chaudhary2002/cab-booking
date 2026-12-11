part of 'notifications_cubit.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = StateStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
    this.actionError,
  });

  final StateStatus status;
  final List<AppNotification> items;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// Full-screen load failure.
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  /// One-off failure of an action (mark as read), shown as a snackbar.
  final String? actionError;

  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    StateStatus? status,
    List<AppNotification>? items,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    Failure? failure,
    String? actionError,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: failure,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    page,
    hasMore,
    isLoadingMore,
    failure,
    actionError,
  ];
}
