import 'package:equatable/equatable.dart';

import '../../../../shared/enums/app_enums.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.rideId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final bool isRead;
  final DateTime createdAt;
  final String? rideId;

  AppNotification markedRead() => AppNotification(
    id: id,
    title: title,
    body: body,
    type: type,
    isRead: true,
    createdAt: createdAt,
    rideId: rideId,
  );

  @override
  List<Object?> get props => [id, title, body, type, isRead, createdAt, rideId];
}

class NotificationPage extends Equatable {
  const NotificationPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });

  final List<AppNotification> items;
  final int page;
  final bool hasMore;

  @override
  List<Object?> get props => [items, page, hasMore];
}
