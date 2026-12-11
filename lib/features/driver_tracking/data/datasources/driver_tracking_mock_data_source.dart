import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_ride_controls.dart';
import '../../../../core/mock/mock_ride_server.dart';
import '../../../../core/mock/mock_route_geometry.dart';
import '../../../../core/mock/mock_session.dart';
import '../../../../shared/entities/geo_point.dart';
import '../models/driver_tracking_models.dart';
import 'driver_tracking_data_source.dart';

class DriverTrackingMockDataSource implements DriverTrackingDataSource {
  const DriverTrackingMockDataSource({
    required this._simulator,
    required this._session,
    required this._rides,
    required this._controls,
  });

  final MockApiSimulator _simulator;
  final MockSession _session;
  final MockRideServer _rides;
  final MockRideControls _controls;

  static const List<String> _categories = [
    'bike',
    'auto',
    'mini',
    'sedan',
    'premium',
  ];

  @override
  Future<RideTrackingModel> getRideTracking(String rideId) => _simulator(
    () async => RideTrackingModel.fromJson(
      _rides.tracking(await _session.requireUserId(), rideId),
    ),
    latency: const Duration(milliseconds: 200),
  );

  /// Simulated vehicles circling slowly around [lat]/[lng].
  @override
  Future<List<NearbyDriverModel>> getNearbyDrivers(
    double lat,
    double lng, {
    String? category,
  }) => _simulator(() {
    final center = GeoPoint(lat, lng);
    final t = _controls.now().millisecondsSinceEpoch / 60000; // minutes
    final drivers = <NearbyDriverModel>[];
    for (var i = 0; i < 8; i++) {
      final cat = _categories[i % _categories.length];
      if (category != null && cat != category) continue;
      final bearing = (i * 45 + t * 12) % 360;
      final km = 0.4 + (i % 4) * 0.35;
      final point = MockRouteGeometry.offset(center, km, bearing);
      drivers.add(
        NearbyDriverModel.fromJson({
          'id': 'near_$i',
          'category': cat,
          'location': {'lat': point.latitude, 'lng': point.longitude},
          'heading': (bearing + 90) % 360,
        }),
      );
    }
    return drivers;
  }, latency: const Duration(milliseconds: 300));
}
