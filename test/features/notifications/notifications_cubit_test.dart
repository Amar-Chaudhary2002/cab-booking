import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/mock/mock_database.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/notifications/data/datasources/notification_mock_data_source.dart';
import 'package:ryvo_passenger/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:ryvo_passenger/features/notifications/presentation/cubit/notifications_cubit.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/test_app.dart';

void main() {
  setUp(setUpTestDependencies);
  tearDown(sl.reset);

  test('the demo account sees its notifications, newest first', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    await cubit.load();

    expect(cubit.state.status, StateStatus.success);
    expect(cubit.state.items, hasLength(6));
    expect(cubit.state.unreadCount, 2);
    final dates = cubit.state.items.map((n) => n.createdAt).toList();
    expect(
      dates,
      orderedEquals(List<DateTime>.of(dates)..sort((a, b) => b.compareTo(a))),
    );
  });

  test('marking one as read is persisted', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    await cubit.load();
    final unread = cubit.state.items.firstWhere((n) => !n.isRead);

    await cubit.markAsRead(unread.id);
    expect(cubit.state.unreadCount, 1);

    final page = (await sl<GetNotifications>()(1)).valueOrNull!;
    expect(page.items.firstWhere((n) => n.id == unread.id).isRead, isTrue);
  });

  test('a failed mark-as-read is rolled back with an error', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    await cubit.load();
    final unread = cubit.state.items.firstWhere((n) => !n.isRead);

    sl<MockApiSimulator>().failNext(MockFault.network);
    await cubit.markAsRead(unread.id);
    expect(cubit.state.unreadCount, 2);
    expect(cubit.state.actionError, isNotNull);
  });

  test('mark all as read', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    await cubit.load();
    await cubit.markAllAsRead();
    expect(cubit.state.unreadCount, 0);

    await cubit.load();
    expect(cubit.state.unreadCount, 0);
  });

  test('pages through long lists', () async {
    final userId = await signIn();
    for (var i = 0; i < 25; i++) {
      NotificationMockDataSource.push(
        sl<MockDatabase>(),
        userId: userId,
        title: 'Update $i',
        body: 'Body',
        type: 'system',
      );
    }
    final cubit = sl<NotificationsCubit>();
    await cubit.load();
    final firstPage = cubit.state.items.length;
    expect(cubit.state.hasMore, isTrue);

    await cubit.loadMore();
    expect(cubit.state.items.length, greaterThan(firstPage));
  });

  test('load failure shows a full error; retry recovers', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    sl<MockApiSimulator>().failNext(MockFault.server);
    await cubit.load();
    expect(cubit.state.status, StateStatus.failure);
    expect(cubit.state.errorMessage, isNotNull);

    await cubit.load();
    expect(cubit.state.status, StateStatus.success);
  });

  test('reset forgets the previous user', () async {
    await signIn();
    final cubit = sl<NotificationsCubit>();
    await cubit.load();
    cubit.reset();
    expect(cubit.state, const NotificationsState());
  });
}
