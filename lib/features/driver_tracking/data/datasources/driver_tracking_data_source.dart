import '../models/driver_tracking_models.dart';

abstract interface class DriverTrackingDataSource {
  Future<RideTrackingModel> getRideTracking(String rideId);
  Future<List<NearbyDriverModel>> getNearbyDrivers(
    double lat,
    double lng, {
    String? category,
  });
}
