import '../../../../core/network/paged_response.dart';
import '../models/notification_model.dart';

abstract interface class NotificationDataSource {
  Future<PagedResponse<NotificationModel>> getNotifications({
    required int page,
    required int limit,
  });
  Future<NotificationModel> markAsRead(String id);
  Future<void> markAllAsRead();
}
