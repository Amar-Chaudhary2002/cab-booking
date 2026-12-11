import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/ride.dart';
import '../entities/fare_estimate.dart';
import '../entities/ride_page.dart';

abstract interface class RideRepository {
  Future<RouteEstimate> estimateRoute({
    required GeoPoint pickup,
    required GeoPoint destination,
  });

  Future<Ride> bookRide(BookingDraft draft);

  Future<Ride> getRide(String rideId);

  /// The ride in progress, if any.
  Future<Ride?> getActiveRide();

  Future<RidePage> getRideHistory({
    required RideHistoryFilter filter,
    int page = 1,
  });

  Future<Ride> cancelRide(String rideId, {required String reason});

  Future<Ride> rateRide(String rideId, {required int rating, String? comment});
}
