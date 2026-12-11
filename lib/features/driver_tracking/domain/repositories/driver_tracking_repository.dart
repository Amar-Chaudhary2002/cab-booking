import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/ride_category.dart';
import '../entities/ride_tracking.dart';

abstract interface class DriverTrackingRepository {
  Future<RideTracking> getRideTracking(String rideId);

  Future<List<NearbyDriver>> getNearbyDrivers(
    GeoPoint near, {
    RideCategory? category,
  });
}
