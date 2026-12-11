import '../../../../core/error/exception_mapper.dart';
import '../../../../core/network/paged_response.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/models/geo_point_model.dart';
import '../../../../shared/models/place_model.dart';
import '../../../../shared/models/ride_model.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/ride_page.dart';
import '../../domain/repositories/ride_repository.dart';
import '../datasources/ride_data_source.dart';
import '../models/ride_request_models.dart';

class RideRepositoryImpl implements RideRepository {
  const RideRepositoryImpl(this._remote);

  final RideDataSource _remote;

  @override
  Future<RouteEstimate> estimateRoute({
    required GeoPoint pickup,
    required GeoPoint destination,
  }) => guardApiCall(() async {
    final m = await _remote.estimateFare(
      FareEstimateRequest(
        pickup: GeoPointModel.fromEntity(pickup),
        destination: GeoPointModel.fromEntity(destination),
      ),
    );
    return RouteEstimate(
      estimateId: m.estimateId,
      distanceKm: m.distanceKm,
      durationMinutes: m.durationMinutes,
      surgeMultiplier: m.surgeMultiplier,
      route: m.route.map((p) => p.toEntity()).toList(),
      availability: [
        for (final o in m.options)
          CategoryAvailability(
            category: o.category,
            etaMinutes: o.etaMinutes,
            available: o.available,
          ),
      ],
      expiresAt: m.expiresAt,
    );
  });

  @override
  Future<Ride> bookRide(BookingDraft draft) => guardApiCall(
    () async => (await _remote.bookRide(
      BookingRequest(
        estimateId: draft.estimate.route.estimateId,
        pickup: PlaceModel.fromEntity(draft.pickup),
        destination: PlaceModel.fromEntity(draft.destination),
        category: draft.option.category,
        paymentMethod: draft.paymentMethod.type,
        paymentMethodId: draft.paymentMethod.id,
        quotedFare: FareBreakdownModel.fromEntity(draft.option.fare),
      ),
    )).toEntity(),
  );

  @override
  Future<Ride> getRide(String rideId) =>
      guardApiCall(() async => (await _remote.getRide(rideId)).toEntity());

  @override
  Future<Ride?> getActiveRide() => guardApiCall(() async {
    final page = await _remote.getRideHistory(
      page: 1,
      limit: 1,
      status: 'ACTIVE',
    );
    return page.items.firstOrNull?.toEntity();
  });

  @override
  Future<RidePage> getRideHistory({
    required RideHistoryFilter filter,
    int page = 1,
  }) => guardApiCall(() async {
    final response = await _remote.getRideHistory(
      page: page,
      limit: PagedResponse.defaultPageSize,
      status: switch (filter) {
        RideHistoryFilter.completed => 'RIDE_COMPLETED',
        RideHistoryFilter.cancelled => 'RIDE_CANCELLED',
      },
    );
    return RidePage(
      items: response.items.map((r) => r.toEntity()).toList(),
      page: response.page,
      hasMore: response.hasMore,
    );
  });

  @override
  Future<Ride> cancelRide(String rideId, {required String reason}) =>
      guardApiCall(
        () async => (await _remote.cancelRide(
          rideId,
          CancelRideRequest(reason: reason),
        )).toEntity(),
      );

  @override
  Future<Ride> rateRide(
    String rideId, {
    required int rating,
    String? comment,
  }) => guardApiCall(
    () async => (await _remote.rateRide(
      rideId,
      RateRideRequest(rating: rating, comment: comment),
    )).toEntity(),
  );
}
