// Canonical API payloads matching the REST contract (snake_case keys).

Map<String, dynamic> placeJson(
  String id,
  String name,
  double lat,
  double lng,
) => {
  'id': id,
  'name': name,
  'address': '$name, Bengaluru, Karnataka',
  'location': {'lat': lat, 'lng': lng},
};

Map<String, dynamic> driverJson() => {
  'id': 'drv_1',
  'name': 'Ravi Kumar',
  'rating': 4.9,
  'total_trips': 2140,
  'phone_number': '+91 80000 00001',
  'photo_url': 'https://example.com/drivers/1.jpg',
  'vehicle': {
    'model': 'Maruti Suzuki Dzire',
    'color': 'White',
    'plate_number': 'KA 01 AB 1234',
    'category': 'sedan',
  },
};

Map<String, dynamic> rideJson({String status = 'DRIVER_ASSIGNED'}) => {
  'id': 'ride_1',
  'status': status,
  'category': 'sedan',
  'pickup': placeJson('p1', 'MG Road', 12.9756, 77.6051),
  'destination': placeJson('p2', 'Indiranagar', 12.9784, 77.6408),
  'fare': {
    'base_fare': 50.0,
    'distance_fare': 72.0,
    'time_fare': 18.0,
    'booking_fee': 10.0,
    'surge_charge': 0.0,
    'taxes': 7.5,
    'discount': 0.0,
    'total': 157.5,
  },
  'payment_method': 'upi',
  'payment_method_id': 'pm_upi',
  'distance_km': 4.2,
  'duration_minutes': 16,
  'requested_at': '2026-12-05T10:15:00.000Z',
  'driver': driverJson(),
  'ride_otp': '4821',
};

Map<String, dynamic> fareEstimateJson() => {
  'estimate_id': 'est_1',
  'distance_km': 4.2,
  'duration_minutes': 16,
  'surge_multiplier': 1.2,
  'route': [
    {'lat': 12.9756, 'lng': 77.6051},
    {'lat': 12.9784, 'lng': 77.6408},
  ],
  'options': [
    {'category': 'bike', 'eta_minutes': 3, 'available': true},
    {'category': 'premium', 'eta_minutes': 9, 'available': false},
  ],
  'expires_at': '2026-12-05T10:20:00.000Z',
};
