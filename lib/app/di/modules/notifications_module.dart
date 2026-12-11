import 'package:get_it/get_it.dart';

import '../../../core/mock/mock_api_simulator.dart';
import '../../../core/mock/mock_database.dart';
import '../../../core/mock/mock_session.dart';
import '../../../features/notifications/data/datasources/notification_data_source.dart';
import '../../../features/notifications/data/datasources/notification_mock_data_source.dart';
import '../../../features/notifications/data/repositories/notification_repository_impl.dart';
import '../../../features/notifications/domain/repositories/notification_repository.dart';
import '../../../features/notifications/domain/usecases/notification_usecases.dart';
import '../../../features/notifications/presentation/cubit/notifications_cubit.dart';

void registerNotificationsModule(GetIt sl) {
  sl
    ..registerLazySingleton<NotificationDataSource>(
      () => NotificationMockDataSource(
        simulator: sl<MockApiSimulator>(),
        database: sl<MockDatabase>(),
        session: sl<MockSession>(),
      ),
    )
    ..registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(sl<NotificationDataSource>()),
    )
    ..registerLazySingleton(
      () => GetNotifications(sl<NotificationRepository>()),
    )
    ..registerLazySingleton(
      () => MarkNotificationRead(sl<NotificationRepository>()),
    )
    ..registerLazySingleton(
      () => MarkAllNotificationsRead(sl<NotificationRepository>()),
    )
    ..registerFactory(
      () => NotificationsCubit(
        getNotifications: sl<GetNotifications>(),
        markNotificationRead: sl<MarkNotificationRead>(),
        markAllNotificationsRead: sl<MarkAllNotificationsRead>(),
      ),
    );
}
