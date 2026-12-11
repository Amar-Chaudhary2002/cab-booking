import 'mock_database.dart';

/// Table names of the in-app mock backend, shared by mock data sources that
/// touch each other's data the way services on a real backend would.
abstract final class MockTables {
  static const String users = 'users';
  static const String notifications = 'notifications';
  static const String recentPlaces = 'recent_places';
  static const String fareEstimates = 'fare_estimates';
  static const String rides = 'rides';
  static const String paymentMethods = 'payment_methods';
  static const String payments = 'payments';
  static const String walletTransactions = 'wallet_transactions';
  static const String commerceSeeded = 'commerce_seeded_users';
}

/// Small helpers for cross-service side effects in the mock backend.
abstract final class MockBackendEvents {
  static void pushNotification(
    MockDatabase db, {
    required String userId,
    required String title,
    required String body,
    required String type,
    String? rideId,
    DateTime? at,
  }) {
    final id = db.nextId('ntf');
    db.upsert(MockTables.notifications, id, {
      'id': id,
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'is_read': false,
      'created_at': (at ?? DateTime.now()).toUtc().toIso8601String(),
      'ride_id': ?rideId,
    });
  }

  /// Moves [place] to the top of the user's recent places.
  static void recordRecentPlace(
    MockDatabase db,
    String userId,
    Map<String, dynamic> place,
  ) {
    final existing = db.where(
      MockTables.recentPlaces,
      (row) =>
          row['user_id'] == userId &&
          (row['place'] as Map)['id'] == place['id'],
    );
    for (final row in existing) {
      db.delete(MockTables.recentPlaces, row['id'] as String);
    }
    final id = db.nextId('rec');
    db.upsert(MockTables.recentPlaces, id, {
      'id': id,
      'user_id': userId,
      'place': place,
      'used_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
