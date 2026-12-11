import '../network/api_exception.dart';
import 'mock_database.dart';
import 'mock_driver_pool.dart';
import 'mock_ride_controls.dart';
import 'mock_session.dart';
import 'mock_tables.dart';

/// Payment methods and the wallet ledger of the mock backend.
///
/// No real money moves and no payment gateway is contacted. Cards are stored
/// as brand + last four digits only.
class MockCommerceServer {
  MockCommerceServer({required MockDatabase database, required this._controls})
    : _db = database;

  final MockDatabase _db;
  final MockRideControls _controls;

  static const double minTopUp = 10;
  static const double maxTopUp = 10000;
  static const double maxWalletBalance = 20000;
  static final RegExp _upiId = RegExp(
    r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z]{2,64}$',
  );

  DateTime get _now => _controls.now().toUtc();

  // ---------------------------------------------------------------------------
  // Payment methods

  List<Map<String, dynamic>> methods(String userId) {
    ensureSeeded(userId);
    const order = ['cash', 'wallet', 'upi', 'card'];
    return _db.where(MockTables.paymentMethods, (m) => m['user_id'] == userId)
      ..sort((a, b) {
        final byType = order
            .indexOf(a['type'] as String)
            .compareTo(order.indexOf(b['type'] as String));
        return byType != 0
            ? byType
            : (a['id'] as String).compareTo(b['id'] as String);
      });
  }

  Map<String, dynamic> requireMethod(String userId, String methodId) {
    ensureSeeded(userId);
    final method = _db.find(MockTables.paymentMethods, methodId);
    if (method == null || method['user_id'] != userId) {
      throw const ValidationException(
        'Choose a valid payment method.',
        fieldErrors: {'payment_method_id': 'Choose a valid payment method.'},
      );
    }
    return method;
  }

  Map<String, dynamic> addMethod(String userId, Map<String, dynamic> request) {
    ensureSeeded(userId);
    final type = request['type'] as String;
    final Map<String, dynamic> row;
    switch (type) {
      case 'upi':
        final upiId = (request['upi_id'] as String? ?? '').trim().toLowerCase();
        if (!_upiId.hasMatch(upiId)) {
          throw const ValidationException(
            'Enter a valid UPI ID, like name@bank.',
            fieldErrors: {'upi_id': 'Enter a valid UPI ID, like name@bank.'},
          );
        }
        final duplicate = methods(userId)
            .any((m) => m['type'] == 'upi' && m['detail'] == upiId);
        if (duplicate) {
          throw const ConflictException(
            'This UPI ID is already saved.',
            code: 'DUPLICATE_METHOD',
          );
        }
        row = {'label': 'UPI', 'detail': upiId};
      case 'card':
        final last4 = request['card_last4'] as String? ?? '';
        final brand = request['card_brand'] as String? ?? '';
        if (!RegExp(r'^\d{4}$').hasMatch(last4) || brand.isEmpty) {
          throw const ValidationException(
            'Enter the card brand and its last 4 digits.',
            fieldErrors: {'card_last4': 'Enter the last 4 digits.'},
          );
        }
        row = {'label': '$brand card', 'detail': '•••• $last4'};
      default:
        throw const ValidationException('This payment method cannot be added.');
    }
    final id = _db.nextId('pm');
    final method = {
      'id': id,
      'user_id': userId,
      'type': type,
      ...row,
      'is_default': false,
    };
    _db.upsert(MockTables.paymentMethods, id, method);
    return method;
  }

  // ---------------------------------------------------------------------------
  // Wallet

  double balanceOf(String userId) {
    ensureSeeded(userId);
    final last = _transactions(userId).firstOrNull;
    return last == null ? 0 : (last['balance_after'] as num).toDouble();
  }

  Map<String, dynamic> balance(String userId) {
    final txns = _transactions(userId);
    return {
      'balance': balanceOf(userId),
      'currency': 'INR',
      'updated_at':
          (txns.firstOrNull?['created_at'] as String?) ??
          _now.toIso8601String(),
    };
  }

  void requireWalletBalance(String userId, double amount) {
    if (balanceOf(userId) < amount) {
      throw const ConflictException(
        'Your wallet balance is too low for this ride. Add money or choose '
        'another payment method.',
        code: 'INSUFFICIENT_BALANCE',
      );
    }
  }

  /// Newest first; [type] is `credit`, `debit` or null.
  List<Map<String, dynamic>> transactions(String userId, {String? type}) {
    ensureSeeded(userId);
    final all = _transactions(userId);
    return type == null ? all : all.where((t) => t['type'] == type).toList();
  }

  List<Map<String, dynamic>> _transactions(String userId) =>
      _db.where(MockTables.walletTransactions, (t) => t['user_id'] == userId)
        ..sort((a, b) {
          final byDate = (b['created_at'] as String).compareTo(
            a['created_at'] as String,
          );
          return byDate != 0
              ? byDate
              : (b['id'] as String).compareTo(a['id'] as String);
        });

  Map<String, dynamic> addMoney(
    String userId, {
    required double amount,
    required String paymentMethodId,
  }) {
    final method = requireMethod(userId, paymentMethodId);
    if (method['type'] != 'upi' && method['type'] != 'card') {
      throw const ValidationException(
        'Add money using UPI or a card.',
        fieldErrors: {'payment_method_id': 'Add money using UPI or a card.'},
      );
    }
    if (amount < minTopUp || amount > maxTopUp) {
      throw const ValidationException(
        'Enter an amount between ₹10 and ₹10,000.',
        fieldErrors: {'amount': 'Enter an amount between ₹10 and ₹10,000.'},
      );
    }
    if (balanceOf(userId) + amount > maxWalletBalance) {
      throw const ConflictException(
        'Wallet balance cannot exceed ₹20,000.',
        code: 'WALLET_LIMIT',
      );
    }
    final txn = recordTransaction(
      userId,
      type: 'credit',
      amount: amount,
      description: 'Added from ${method['label']} ${method['detail'] ?? ''}'
          .trim(),
    );
    return {'transaction': txn, 'wallet': balance(userId)};
  }

  Map<String, dynamic> recordTransaction(
    String userId, {
    required String type,
    required double amount,
    required String description,
    String? referenceId,
    DateTime? at,
  }) {
    final current = _transactions(userId).firstOrNull;
    final before = current == null
        ? 0.0
        : (current['balance_after'] as num).toDouble();
    final after = type == 'credit' ? before + amount : before - amount;
    final id = _db.nextId('wtx');
    final row = {
      'id': id,
      'user_id': userId,
      'type': type,
      'amount': amount,
      'description': description,
      'balance_after': double.parse(after.toStringAsFixed(2)),
      'reference_id': ?referenceId,
      'created_at': (at ?? _now).toUtc().toIso8601String(),
    };
    _db.upsert(MockTables.walletTransactions, id, row);
    return row;
  }

  // ---------------------------------------------------------------------------
  // Payments

  List<Map<String, dynamic>> payments(String userId) {
    ensureSeeded(userId);
    return _db.where(MockTables.payments, (p) => p['user_id'] == userId)..sort(
      (a, b) =>
          (b['created_at'] as String).compareTo(a['created_at'] as String),
    );
  }

  Map<String, dynamic> recordPayment(
    String userId, {
    required String rideId,
    required Map<String, dynamic> method,
    required double amount,
    required String description,
    DateTime? at,
  }) {
    final id = _db.nextId('pay');
    final row = {
      'id': id,
      'user_id': userId,
      'ride_id': rideId,
      'amount': amount,
      'status': 'success',
      'payment_method': method['type'],
      'description': description,
      'created_at': (at ?? _now).toUtc().toIso8601String(),
    };
    _db.upsert(MockTables.payments, id, row);
    return row;
  }

  // ---------------------------------------------------------------------------
  // Seed data

  /// Creates each user's starting payment methods, wallet and (for the demo
  /// account) ride history. Runs once per user.
  void ensureSeeded(String userId) {
    if (_db.find(MockTables.commerceSeeded, userId) != null) return;
    _db.upsert(MockTables.commerceSeeded, userId, {'seeded': true});

    final isDemo = userId == MockAuthConstants.demoUserId;
    void method(String type, String label, {String? detail, bool def = false}) {
      final id = _db.nextId('pm');
      _db.upsert(MockTables.paymentMethods, id, {
        'id': id,
        'user_id': userId,
        'type': type,
        'label': label,
        'detail': ?detail,
        'is_default': def,
      });
    }

    method('cash', 'Cash', def: !isDemo);
    method('wallet', 'Ryvo Wallet');
    if (!isDemo) {
      recordTransaction(
        userId,
        type: 'credit',
        amount: 100,
        description: 'Welcome bonus',
      );
      return;
    }

    method('upi', 'UPI', detail: 'aarav@okbank', def: true);
    method('card', 'Visa card', detail: '•••• 4242');
    _seedDemoHistory(userId);
  }

  void _seedDemoHistory(String userId) {
    final now = _now;
    final methods = this.methods(userId);
    Map<String, dynamic> methodOf(String type) =>
        methods.firstWhere((m) => m['type'] == type);

    recordTransaction(
      userId,
      type: 'credit',
      amount: 1000,
      description: 'Added from UPI aarav@okbank',
      at: now.subtract(const Duration(days: 12)),
    );

    // Completed: home → airport, paid from the wallet.
    final airportAt = now.subtract(const Duration(days: 1, hours: 4));
    _seedRide(
      id: 'ride_demo_airport',
      userId: userId,
      status: 'RIDE_COMPLETED',
      category: 'mini',
      pickup: _hsr,
      destination: _airport,
      fare: _fare(50, 473.2, 196, 10, 0, 36.46, 766),
      method: methodOf('wallet'),
      distanceKm: 36.4,
      durationMinutes: 98,
      requestedAt: airportAt,
      driverId: 'drv_manju',
      rating: 4,
    );
    recordTransaction(
      userId,
      type: 'debit',
      amount: 766,
      description: 'Ride to Kempegowda International Airport',
      referenceId: 'ride_demo_airport',
      at: airportAt.add(const Duration(minutes: 110)),
    );
    recordPayment(
      userId,
      rideId: 'ride_demo_airport',
      method: methodOf('wallet'),
      amount: 766,
      description: 'Ride to Kempegowda International Airport',
      at: airportAt.add(const Duration(minutes: 110)),
    );
    recordTransaction(
      userId,
      type: 'credit',
      amount: 50,
      description: 'Cashback on your airport trip',
      referenceId: 'ride_demo_airport',
      at: airportAt.add(const Duration(hours: 2)),
    );

    // Completed: Koramangala → Indiranagar, paid by UPI.
    final indiranagarAt = now.subtract(const Duration(days: 2, hours: 1));
    _seedRide(
      id: 'ride_demo_indiranagar',
      userId: userId,
      status: 'RIDE_COMPLETED',
      category: 'mini',
      pickup: _koramangala,
      destination: _indiranagar,
      fare: _fare(50, 83.2, 38, 10, 0, 9.06, 190),
      method: methodOf('upi'),
      distanceKm: 6.4,
      durationMinutes: 19,
      requestedAt: indiranagarAt,
      driverId: 'drv_ravi',
      rating: 5,
    );
    recordPayment(
      userId,
      rideId: 'ride_demo_indiranagar',
      method: methodOf('upi'),
      amount: 190,
      description: 'Ride to Indiranagar 100 Feet Road',
      at: indiranagarAt.add(const Duration(minutes: 25)),
    );

    // Cancelled by the passenger after a driver was assigned.
    _seedRide(
      id: 'ride_demo_cancelled',
      userId: userId,
      status: 'RIDE_CANCELLED',
      category: 'auto',
      pickup: _hsr,
      destination: _ubCity,
      fare: _fare(30, 125.4, 52.5, 5, 0, 10.65, 224),
      method: methodOf('cash'),
      distanceKm: 11.4,
      durationMinutes: 35,
      requestedAt: now.subtract(const Duration(days: 6, hours: 3)),
      driverId: 'drv_imran',
      cancellationReason: 'Driver was taking too long',
    );
  }

  void _seedRide({
    required String id,
    required String userId,
    required String status,
    required String category,
    required Map<String, dynamic> pickup,
    required Map<String, dynamic> destination,
    required Map<String, dynamic> fare,
    required Map<String, dynamic> method,
    required double distanceKm,
    required int durationMinutes,
    required DateTime requestedAt,
    required String driverId,
    int? rating,
    String? cancellationReason,
  }) {
    final completed = status == 'RIDE_COMPLETED';
    final startedAt = requestedAt.add(const Duration(minutes: 8));
    _db.upsert(MockTables.rides, id, {
      'id': id,
      'user_id': userId,
      'status': status,
      'category': category,
      'pickup': pickup,
      'destination': destination,
      'fare': fare,
      'payment_method': method['type'],
      'payment_method_id': method['id'],
      'distance_km': distanceKm,
      'duration_minutes': durationMinutes,
      'requested_at': requestedAt.toIso8601String(),
      'driver': MockDriverPool.byId(driverId),
      'ride_otp': '4826',
      if (completed) ...{
        'started_at': startedAt.toIso8601String(),
        'completed_at': startedAt
            .add(Duration(minutes: durationMinutes))
            .toIso8601String(),
        'payment_status': 'paid',
      },
      if (!completed) ...{
        'cancelled_at': requestedAt
            .add(const Duration(minutes: 6))
            .toIso8601String(),
        'cancellation_reason': ?cancellationReason,
        'payment_status': 'not_required',
      },
      'rating': ?rating,
      'search_started_at': requestedAt.toIso8601String(),
      'no_driver': false,
      'route': [pickup['location'], destination['location']],
    });
  }

  static Map<String, dynamic> _fare(
    double base,
    double distance,
    double time,
    double fee,
    double surge,
    double taxes,
    double total,
  ) => {
    'base_fare': base,
    'distance_fare': distance,
    'time_fare': time,
    'booking_fee': fee,
    'surge_charge': surge,
    'taxes': taxes,
    'discount': 0.0,
    'total': total,
  };

  static Map<String, dynamic> _place(
    String id,
    String name,
    String address,
    double lat,
    double lng,
  ) => {
    'id': id,
    'name': name,
    'address': address,
    'location': {'lat': lat, 'lng': lng},
  };

  static final _hsr = _place(
    'plc_hsr',
    'HSR Layout Sector 2',
    'HSR Layout, Bengaluru 560102',
    12.9121,
    77.6446,
  );
  static final _airport = _place(
    'plc_airport',
    'Kempegowda International Airport',
    'Devanahalli, Bengaluru 560300',
    13.1986,
    77.7066,
  );
  static final _koramangala = _place(
    'plc_koramangala',
    'Koramangala 5th Block',
    'Koramangala, Bengaluru 560095',
    12.9352,
    77.6245,
  );
  static final _indiranagar = _place(
    'plc_indiranagar',
    'Indiranagar 100 Feet Road',
    'HAL 2nd Stage, Indiranagar, Bengaluru 560038',
    12.9784,
    77.6408,
  );
  static final _ubCity = _place(
    'plc_ub_city',
    'UB City',
    'Vittal Mallya Rd, Bengaluru 560001',
    12.9716,
    77.5960,
  );
}
