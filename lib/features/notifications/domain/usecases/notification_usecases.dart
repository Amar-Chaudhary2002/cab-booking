import '../../../../core/usecase/usecase.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class GetNotifications implements UseCase<NotificationPage, int> {
  const GetNotifications(this._repository);

  final NotificationRepository _repository;

  /// [page] is 1-based.
  @override
  Future<NotificationPage> call(int page) =>
      _repository.getNotifications(page: page);
}

class MarkNotificationRead implements UseCase<AppNotification, String> {
  const MarkNotificationRead(this._repository);

  final NotificationRepository _repository;

  @override
  Future<AppNotification> call(String id) => _repository.markAsRead(id);
}

class MarkAllNotificationsRead implements UseCase<void, NoParams> {
  const MarkAllNotificationsRead(this._repository);

  final NotificationRepository _repository;

  @override
  Future<void> call([NoParams _ = const NoParams()]) =>
      _repository.markAllAsRead();
}
