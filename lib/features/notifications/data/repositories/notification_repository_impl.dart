import '../../../../core/error/exception_mapper.dart';
import '../../../../core/network/paged_response.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_data_source.dart';
import '../models/notification_model.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  const NotificationRepositoryImpl(this._remote);

  final NotificationDataSource _remote;

  @override
  Future<NotificationPage> getNotifications({int page = 1}) =>
      guardApiCall(() async {
        final response = await _remote.getNotifications(
          page: page,
          limit: PagedResponse.defaultPageSize,
        );
        return NotificationPage(
          items: response.items.map(_toEntity).toList(),
          page: response.page,
          hasMore: response.hasMore,
        );
      });

  @override
  Future<AppNotification> markAsRead(String id) =>
      guardApiCall(() async => _toEntity(await _remote.markAsRead(id)));

  @override
  Future<void> markAllAsRead() => guardApiCall(() async {
    await _remote.markAllAsRead();
  });

  static AppNotification _toEntity(NotificationModel model) => AppNotification(
    id: model.id,
    title: model.title,
    body: model.body,
    type: model.type,
    isRead: model.isRead,
    createdAt: model.createdAt,
    rideId: model.rideId,
  );
}
