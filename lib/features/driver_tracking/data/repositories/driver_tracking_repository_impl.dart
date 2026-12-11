import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/models/json_converters.dart';
import '../../domain/entities/ride_tracking.dart';
import '../../domain/repositories/driver_tracking_repository.dart';
import '../datasources/driver_tracking_data_source.dart';

class DriverTrackingRepositoryImpl implements DriverTrackingRepository {
  const DriverTrackingRepositoryImpl(this._remote);

  final DriverTrackingDataSource _remote;

  @override
  Future<RideTracking> getRideTracking(String rideId) => guardApiCall(() async {
    final m = await _remote.getRideTracking(rideId);
    return RideTracking(
      rideId: m.rideId,
      status: m.status,
      driver: m.driver?.toEntity(),
      driverLocation: m.driverLocation?.toEntity(),
      heading: m.heading,
      etaMinutes: m.etaMinutes,
      distanceRemainingKm: m.distanceRemainingKm,
      progress: m.progress,
      updatedAt: m.updatedAt,
    );
  });

  @override
  Future<List<NearbyDriver>> getNearbyDrivers(
    GeoPoint near, {
    RideCategory? category,
  }) => guardApiCall(() async {
    final drivers = await _remote.getNearbyDrivers(
      near.latitude,
      near.longitude,
      category: category == null
          ? null
          : const RideCategoryConverter().toJson(category),
    );
    return [
      for (final d in drivers)
        NearbyDriver(
          id: d.id,
          category: d.category,
          location: d.location.toEntity(),
          heading: d.heading,
        ),
    ];
  });
}
