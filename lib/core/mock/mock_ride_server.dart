import 'dart:math' as math;

import '../../shared/entities/geo_point.dart';
import '../network/api_exception.dart';
import 'mock_commerce_server.dart';
import 'mock_database.dart';
import 'mock_driver_pool.dart';
import 'mock_ride_controls.dart';
import 'mock_route_geometry.dart';
import 'mock_tables.dart';

/// The simulated ride service of the mock backend.
///
/// A ride's lifecycle is a pure function of time since the request (see
/// [statusAt]): there is no background timer, so the state is correct
/// whenever it is read, and survives app restarts. Reads persist status
/// changes and fire their side effects (driver assignment, notifications)
/// exactly once.
///
/// Driver positions are interpolated along synthetic paths. They are a
/// simulation, not GPS data.
class MockRideServer {
  MockRideServer({
    required MockDatabase database,
    required this._controls,
    required this._commerce,
  }) : _db = database;

  final MockDatabase _db;
  final MockRideControls _controls;
  final MockCommerceServer _commerce;

  // Timeline, in simulated seconds from the (latest) driver search.
  static const double searchSeconds = 6;
  static const double assignedSeconds = 2;
  static const double approachSeconds = 20;
  static const double waitAtPickupSeconds = 8;
  static const double noDriverAfterSeconds = 10;

  static const Duration estimateValidity = Duration(minutes: 15);
  static const String _active = 'ACTIVE';
  static const String _cancelledFilter = 'RIDE_CANCELLED';

  DateTime get _now => _controls.now().toUtc();

  // ---------------------------------------------------------------------------
  // Estimates

  Map<String, dynamic> estimate({
    required String userId,
    required GeoPoint pickup,
    required GeoPoint destination,
  }) {
    if (pickup.distanceKmTo(destination) < 0.2) {
      throw const ValidationException(
        'Pickup and destination are too close to book a ride.',
      );
    }
    final route = MockRouteGeometry.route(pickup, destination);
    final distanceKm = _round(MockRouteGeometry.lengthKm(route), 1);
    final duration = MockRouteGeometry.durationMinutes(distanceKm);
    final id = _db.nextId('est');
    final seed = id.hashCode;

    final options = [
      for (final (i, category) in const [
        'bike',
        'auto',
        'mini',
        'sedan',
        'premium',
      ].indexed)
        {
          'category': category,
          'eta_minutes':
              2 + (seed + i * 7).abs() % 6 + (category == 'premium' ? 3 : 0),
          // Bikes don't take long trips.
          'available': !(category == 'bike' && distanceKm > 25),
        },
    ];

    final row = {
      'estimate_id': id,
      'user_id': userId,
      'distance_km': distanceKm,
      'duration_minutes': duration,
      'surge_multiplier': _surgeAt(_controls.now()),
      'route': [for (final p in route) _point(p)],
      'options': options,
      'expires_at': _now.add(estimateValidity).toIso8601String(),
    };
    _db.upsert(MockTables.fareEstimates, id, row);
    return row;
  }

  /// Busier (and pricier) during commute hours.
  static double _surgeAt(DateTime localTime) {
    final h = localTime.hour;
    return (h >= 8 && h < 10) || (h >= 18 && h < 21) ? 1.25 : 1.0;
  }

  // ---------------------------------------------------------------------------
  // Booking

  Map<String, dynamic> book({
    required String userId,
    required Map<String, dynamic> request,
  }) {
    final estimate = _db.find(
      MockTables.fareEstimates,
      request['estimate_id'] as String,
    );
    if (estimate == null ||
        estimate['user_id'] != userId ||
        DateTime.parse(estimate['expires_at'] as String).isBefore(_now)) {
      throw const ConflictException(
        'Prices have been updated. Please review your fare and try again.',
        code: 'ESTIMATE_EXPIRED',
      );
    }
    final category = request['category'] as String;
    final option = (estimate['options'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((o) => o['category'] == category);
    if (option['available'] != true) {
      throw const ConflictException(
        'This ride type is not available for this trip.',
        code: 'CATEGORY_UNAVAILABLE',
      );
    }
    if (activeRideFor(userId) != null) {
      throw const ConflictException(
        'You already have a ride in progress.',
        code: 'RIDE_IN_PROGRESS',
      );
    }

    final fare = Map<String, dynamic>.from(request['quoted_fare'] as Map);
    final method = _commerce.requireMethod(
      userId,
      request['payment_method_id'] as String,
    );
    if (method['type'] == 'wallet') {
      _commerce.requireWalletBalance(userId, (fare['total'] as num).toDouble());
    }

    final id = _db.nextId('ride');
    final now = _now;
    final row = <String, dynamic>{
      'id': id,
      'user_id': userId,
      'status': 'SEARCHING',
      'category': category,
      'pickup': request['pickup'],
      'destination': request['destination'],
      'fare': fare,
      'payment_method': method['type'],
      'payment_method_id': method['id'],
      'distance_km': estimate['distance_km'],
      'duration_minutes': estimate['duration_minutes'],
      'requested_at': now.toIso8601String(),
      'ride_otp': (1000 + _controls.random.nextInt(9000)).toString(),
      // Server-side fields (not part of the ride contract).
      'search_started_at': now.toIso8601String(),
      'no_driver': _controls.rollNoDriver(),
      'route': estimate['route'],
      'payment_status': 'pending',
    };
    _db.upsert(MockTables.rides, id, row);
    MockBackendEvents.recordRecentPlace(
      _db,
      userId,
      Map<String, dynamic>.from(request['destination'] as Map),
    );
    return row;
  }

  // ---------------------------------------------------------------------------
  // Reading rides (each read advances the lifecycle)

  Map<String, dynamic> ride(String userId, String rideId) {
    _commerce.ensureSeeded(userId);
    final row = _db.find(MockTables.rides, rideId);
    if (row == null || row['user_id'] != userId) {
      throw const NotFoundException('Ride not found');
    }
    return _advance(row);
  }

  Map<String, dynamic>? activeRideFor(String userId) =>
      ridesFor(userId)
          .where((r) => !_isTerminal(r['status'] as String))
          .firstOrNull;

  /// Newest first. [statusFilter]: a wire status, `ACTIVE`, or null for all.
  /// `RIDE_CANCELLED` also returns rides that found no driver.
  List<Map<String, dynamic>> ridesFor(String userId, {String? statusFilter}) {
    _commerce.ensureSeeded(userId);
    final rows =
        _db
            .where(MockTables.rides, (r) => r['user_id'] == userId)
            .map(_advance)
            .toList()
          ..sort(
            (a, b) => (b['requested_at'] as String).compareTo(
              a['requested_at'] as String,
            ),
          );
    if (statusFilter == null) return rows;
    return rows.where((r) {
      final status = r['status'] as String;
      return switch (statusFilter) {
        _active => !_isTerminal(status),
        _cancelledFilter =>
          status == 'RIDE_CANCELLED' || status == 'DRIVER_NOT_FOUND',
        _ => status == statusFilter,
      };
    }).toList();
  }

  Map<String, dynamic> tracking(String userId, String rideId) {
    final row = ride(userId, rideId);
    final status = row['status'] as String;
    final elapsed = _elapsed(row);
    final pickup = _geo((row['pickup'] as Map)['location'] as Map);
    final destination = _geo((row['destination'] as Map)['location'] as Map);

    GeoPoint? driverAt;
    double? heading;
    double? remainingKm;
    var progress = 0.0;

    switch (status) {
      case 'DRIVER_ASSIGNED':
        final approach = _approachPath(row, pickup);
        driverAt = approach.first;
        heading = approach.first.bearingTo(approach[1]);
        remainingKm = MockRouteGeometry.lengthKm(approach);
      case 'DRIVER_ARRIVING':
        final approach = _approachPath(row, pickup);
        progress = ((elapsed - _arrivingFrom) / approachSeconds).clamp(0, 1);
        final at = MockRouteGeometry.along(approach, progress);
        driverAt = at.point;
        heading = at.heading;
        remainingKm = MockRouteGeometry.lengthKm(approach) * (1 - progress);
      case 'DRIVER_ARRIVED':
        driverAt = pickup;
        remainingKm = 0;
        progress = 1;
      case 'RIDE_STARTED':
        final route = _route(row);
        progress = ((elapsed - _startedFrom) / _tripSeconds(row)).clamp(0, 1);
        final at = MockRouteGeometry.along(route, progress);
        driverAt = at.point;
        heading = at.heading;
        remainingKm = MockRouteGeometry.lengthKm(route) * (1 - progress);
      case 'RIDE_COMPLETED':
        driverAt = destination;
        remainingKm = 0;
        progress = 1;
    }

    return {
      'ride_id': rideId,
      'status': status,
      'driver': ?row['driver'],
      'driver_location': ?(driverAt == null ? null : _point(driverAt)),
      'heading': ?heading,
      'eta_minutes': ?(remainingKm == null
          ? null
          : (remainingKm / MockRouteGeometry.averageSpeedKmh * 60).ceil()),
      'distance_remaining_km': ?(remainingKm == null
          ? null
          : _round(remainingKm, 2)),
      'progress': _round(progress, 3),
      'updated_at': _now.toIso8601String(),
    };
  }

  // ---------------------------------------------------------------------------
  // Cancellation and rating

  Map<String, dynamic> cancel(String userId, String rideId, String reason) {
    final row = ride(userId, rideId);
    const cancellable = {
      'REQUESTED',
      'SEARCHING',
      'DRIVER_ASSIGNED',
      'DRIVER_ARRIVING',
      'DRIVER_ARRIVED',
    };
    if (!cancellable.contains(row['status'])) {
      throw ConflictException(
        row['status'] == 'RIDE_STARTED'
            ? "The trip has started and can't be cancelled."
            : 'This ride can no longer be cancelled.',
        code: 'NOT_CANCELLABLE',
      );
    }
    final updated = {
      ...row,
      'status': 'RIDE_CANCELLED',
      'cancelled_at': _now.toIso8601String(),
      'cancellation_reason': reason,
      'payment_status': 'not_required',
    };
    _db.upsert(MockTables.rides, rideId, updated);
    return updated;
  }

  Map<String, dynamic> rate(
    String userId,
    String rideId,
    int rating,
    String? comment,
  ) {
    final row = ride(userId, rideId);
    if (row['status'] != 'RIDE_COMPLETED') {
      throw const ConflictException(
        'Only completed rides can be rated.',
        code: 'NOT_RATABLE',
      );
    }
    if (rating < 1 || rating > 5) {
      throw const ValidationException(
        'Choose a rating from 1 to 5 stars.',
        fieldErrors: {'rating': 'Choose a rating from 1 to 5 stars.'},
      );
    }
    final updated = {...row, 'rating': rating, 'rating_comment': ?comment};
    _db.upsert(MockTables.rides, rideId, updated);
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Payment

  /// Charges a completed ride. Cash is recorded as collected by the driver;
  /// UPI and card are approved by the simulated processor; wallet payments
  /// are debited from the ledger.
  Map<String, dynamic> processPayment({
    required String userId,
    required String rideId,
    required String paymentMethodId,
    required double amount,
  }) {
    final row = ride(userId, rideId);
    if (row['status'] != 'RIDE_COMPLETED') {
      throw const ConflictException(
        'Payment is taken when the trip ends.',
        code: 'RIDE_NOT_COMPLETED',
      );
    }
    if (row['payment_status'] == 'paid') {
      throw const ConflictException(
        'This ride has already been paid.',
        code: 'ALREADY_PAID',
      );
    }
    final total = ((row['fare'] as Map)['total'] as num).toDouble();
    if ((amount - total).abs() > 0.01) {
      throw const ValidationException('The amount does not match the fare.');
    }
    final method = _commerce.requireMethod(userId, paymentMethodId);
    final description = 'Ride to ${(row['destination'] as Map)['name']}';
    if (method['type'] == 'wallet') {
      _commerce
        ..requireWalletBalance(userId, total)
        ..recordTransaction(
          userId,
          type: 'debit',
          amount: total,
          description: description,
          referenceId: rideId,
        );
    }
    final payment = _commerce.recordPayment(
      userId,
      rideId: rideId,
      method: method,
      amount: total,
      description: description,
    );
    _db.upsert(MockTables.rides, rideId, {
      ...row,
      'payment_status': 'paid',
      'payment_method': method['type'],
      'payment_method_id': method['id'],
    });
    return {
      'transaction_id': payment['id'],
      'status': 'success',
      'amount': total,
      'payment_method': method['type'],
      'message': method['type'] == 'cash'
          ? 'Please pay the driver in cash.'
          : 'Payment successful.',
      'processed_at': payment['created_at'],
    };
  }

  // ---------------------------------------------------------------------------
  // Timeline

  static const double _arrivingFrom = searchSeconds + assignedSeconds;
  static const double _arrivedFrom = _arrivingFrom + approachSeconds;
  static const double _startedFrom = _arrivedFrom + waitAtPickupSeconds;

  double _elapsed(Map<String, dynamic> row) {
    final started = DateTime.parse(row['search_started_at'] as String);
    final ms = _now.difference(started).inMilliseconds;
    return ms / 1000 * _controls.speed;
  }

  static double _tripSeconds(Map<String, dynamic> row) =>
      ((row['duration_minutes'] as num) * 1.5).clamp(20, 45).toDouble();

  /// The status a ride has [elapsed] simulated seconds after its search began.
  static String statusAt(Map<String, dynamic> row, double elapsed) {
    final stored = row['status'] as String;
    if (_isTerminal(stored)) return stored;
    if (row['no_driver'] == true) {
      return elapsed < noDriverAfterSeconds ? 'SEARCHING' : 'DRIVER_NOT_FOUND';
    }
    if (elapsed < searchSeconds) return 'SEARCHING';
    if (elapsed < _arrivingFrom) return 'DRIVER_ASSIGNED';
    if (elapsed < _arrivedFrom) return 'DRIVER_ARRIVING';
    if (elapsed < _startedFrom) return 'DRIVER_ARRIVED';
    if (elapsed < _startedFrom + _tripSeconds(row)) return 'RIDE_STARTED';
    return 'RIDE_COMPLETED';
  }

  static bool _isTerminal(String status) =>
      status == 'RIDE_COMPLETED' ||
      status == 'RIDE_CANCELLED' ||
      status == 'DRIVER_NOT_FOUND';

  /// Persists the current status and applies one-time side effects.
  Map<String, dynamic> _advance(Map<String, dynamic> row) {
    final previous = row['status'] as String;
    final next = statusAt(row, _elapsed(row));
    if (next == previous) return row;

    final updated = {...row, 'status': next};
    final started = DateTime.parse(row['search_started_at'] as String);
    DateTime at(double seconds) => started.add(
      Duration(milliseconds: (seconds / _controls.speed * 1000).round()),
    );

    if (updated['driver'] == null && _hasDriver(next)) {
      updated['driver'] = _assignDriver(row);
    }
    if (next == 'RIDE_STARTED' || next == 'RIDE_COMPLETED') {
      updated['started_at'] ??= at(_startedFrom).toIso8601String();
    }
    if (next == 'RIDE_COMPLETED') {
      final completedAt = at(_startedFrom + _tripSeconds(row));
      updated['completed_at'] = completedAt.toIso8601String();
      final destination = (row['destination'] as Map)['name'];
      final driverName = ((updated['driver'] as Map)['name'] as String)
          .split(' ')
          .first;
      MockBackendEvents.pushNotification(
        _db,
        userId: row['user_id'] as String,
        title: 'Trip to $destination completed',
        body: 'Hope you enjoyed the ride. Rate $driverName to help us improve.',
        type: 'ride',
        rideId: row['id'] as String,
        at: completedAt,
      );
    }
    if (next == 'DRIVER_NOT_FOUND') {
      updated['payment_status'] = 'not_required';
    }
    _db.upsert(MockTables.rides, row['id'] as String, updated);
    return updated;
  }

  static bool _hasDriver(String status) => const {
    'DRIVER_ASSIGNED',
    'DRIVER_ARRIVING',
    'DRIVER_ARRIVED',
    'RIDE_STARTED',
    'RIDE_COMPLETED',
  }.contains(status);

  Map<String, dynamic> _assignDriver(Map<String, dynamic> row) {
    final pool = MockDriverPool.forCategory(row['category'] as String);
    return pool[(row['id'] as String).hashCode.abs() % pool.length];
  }

  /// Where the assigned driver starts, about 1.6 km from the pickup.
  List<GeoPoint> _approachPath(Map<String, dynamic> row, GeoPoint pickup) {
    final bearing = ((row['id'] as String).hashCode.abs() % 360).toDouble();
    final start = MockRouteGeometry.offset(pickup, 1.6, bearing);
    return MockRouteGeometry.route(start, pickup);
  }

  static List<GeoPoint> _route(Map<String, dynamic> row) => [
    for (final p in (row['route'] as List).cast<Map<dynamic, dynamic>>())
      _geo(p),
  ];

  static GeoPoint _geo(Map<dynamic, dynamic> json) => GeoPoint(
    (json['lat'] as num).toDouble(),
    (json['lng'] as num).toDouble(),
  );

  static Map<String, dynamic> _point(GeoPoint p) => {
    'lat': _round(p.latitude, 6),
    'lng': _round(p.longitude, 6),
  };

  static double _round(double value, int places) {
    final f = math.pow(10, places);
    return (value * f).round() / f;
  }
}
