import '../../../../core/network/paged_response.dart';
import '../../../../shared/models/ride_model.dart';
import '../models/ride_request_models.dart';

abstract interface class RideDataSource {
  Future<FareEstimateModel> estimateFare(FareEstimateRequest request);
  Future<RideModel> bookRide(BookingRequest request);
  Future<RideModel> getRide(String rideId);

  /// [status]: a wire status, `ACTIVE` (any non-terminal status), or null.
  /// `RIDE_CANCELLED` also includes rides that found no driver.
  Future<PagedResponse<RideModel>> getRideHistory({
    required int page,
    required int limit,
    String? status,
  });
  Future<RideModel> cancelRide(String rideId, CancelRideRequest request);
  Future<RideModel> rateRide(String rideId, RateRideRequest request);
}
