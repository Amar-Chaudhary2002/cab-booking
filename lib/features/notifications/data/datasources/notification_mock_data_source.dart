import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_database.dart';
import '../../../../core/mock/mock_session.dart';
import '../../../../core/mock/mock_tables.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/paged_response.dart';
import '../models/notification_model.dart';
import 'notification_data_source.dart';

class NotificationMockDataSource implements NotificationDataSource {
  NotificationMockDataSource({
    required this._simulator,
    required MockDatabase database,
    required this._session,
  }) : _db = database;

  static const String table = MockTables.notifications;
  static const String _seededTable = 'notifications_seeded_users';

  final MockApiSimulator _simulator;
  final MockDatabase _db;
  final MockSession _session;

  /// Adds a notification for [userId]. Used by other mock APIs (ride
  /// completed, payment received…) the way a backend would push one.
  static void push(
    MockDatabase db, {
    required String userId,
    required String title,
    required String body,
    required String type,
    String? rideId,
  }) => MockBackendEvents.pushNotification(
    db,
    userId: userId,
    title: title,
    body: body,
    type: type,
    rideId: rideId,
  );

  @override
  Future<PagedResponse<NotificationModel>> getNotifications({
    required int page,
    required int limit,
  }) => _simulator(() async {
    final userId = await _seededUser();
    final rows = _rowsFor(userId)
      ..sort(
        (a, b) =>
            (b['created_at'] as String).compareTo(a['created_at'] as String),
      );
    final start = (page - 1) * limit;
    return PagedResponse(
      items: rows.skip(start).take(limit).map(_toModel).toList(),
      page: page,
      limit: limit,
      total: rows.length,
    );
  });

  @override
  Future<NotificationModel> markAsRead(String id) => _simulator(() async {
    final userId = await _session.requireUserId();
    final row = _db.find(table, id);
    if (row == null || row['user_id'] != userId) {
      throw const NotFoundException('Notification not found');
    }
    final updated = {...row, 'is_read': true};
    _db.upsert(table, id, updated);
    return _toModel(updated);
  }, latency: const Duration(milliseconds: 200));

  @override
  Future<void> markAllAsRead() => _simulator(() async {
    final userId = await _session.requireUserId();
    for (final row in _rowsFor(userId)) {
      if (row['is_read'] != true) {
        _db.upsert(table, row['id'] as String, {...row, 'is_read': true});
      }
    }
  });

  List<Map<String, dynamic>> _rowsFor(String userId) =>
      _db.where(table, (row) => row['user_id'] == userId);

  static NotificationModel _toModel(Map<String, dynamic> row) =>
      NotificationModel.fromJson(row);

  Future<String> _seededUser() async {
    final userId = await _session.requireUserId();
    if (_db.find(_seededTable, userId) != null) return userId;
    _db.upsert(_seededTable, userId, {'seeded': true});

    final now = DateTime.now().toUtc();
    final isDemo = userId == MockAuthConstants.demoUserId;
    final seeds = <(Duration, String, String, String, bool)>[
      (
        const Duration(minutes: 20),
        'Weekend offer: 20% off Premium',
        'Ride Premium this Saturday and Sunday and get 20% off up to ₹100. Applied automatically at checkout.',
        'promotion',
        false,
      ),
      (
        const Duration(hours: 3),
        'Welcome to Ryvo',
        'Thanks for joining. Save your Home and Work addresses to book even faster.',
        'system',
        isDemo, // the demo account has already read it
      ),
      if (isDemo) ...[
        (
          const Duration(days: 1, hours: 2),
          '₹50 cashback added to your wallet',
          'Cashback from your airport trip has been credited to Ryvo Wallet.',
          'payment',
          false,
        ),
        (
          const Duration(days: 2),
          'Trip to Indiranagar completed',
          'You paid ₹190 by UPI. Rate your driver Ravi to help us improve.',
          'ride',
          true,
        ),
        (
          const Duration(days: 4),
          'Safety: share your trip',
          'You can now share live trip status with trusted contacts from the ride screen.',
          'system',
          true,
        ),
        (
          const Duration(days: 9),
          'Payment method updated',
          'Your UPI ID aarav@okbank was added successfully.',
          'payment',
          true,
        ),
      ],
    ];

    for (final (age, title, body, type, read) in seeds) {
      final id = _db.nextId('ntf');
      _db.upsert(table, id, {
        'id': id,
        'user_id': userId,
        'title': title,
        'body': body,
        'type': type,
        'is_read': read,
        'created_at': now.subtract(age).toIso8601String(),
      });
    }
    return userId;
  }
}
