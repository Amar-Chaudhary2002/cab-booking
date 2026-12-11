import '../entities/app_notification.dart';

abstract interface class NotificationRepository {
  Future<NotificationPage> getNotifications({int page = 1});

  Future<AppNotification> markAsRead(String id);

  Future<void> markAllAsRead();
}
