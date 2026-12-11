import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_ride_server.dart';
import '../../../../core/mock/mock_session.dart';
import '../../../../core/network/paged_response.dart';
import '../../../../shared/models/ride_model.dart';
import '../models/ride_request_models.dart';
import 'ride_data_source.dart';

class RideMockDataSource implements RideDataSource {
  const RideMockDataSource({
    required this._simulator,
    required this._session,
    required this._server,
  });

  final MockApiSimulator _simulator;
  final MockSession _session;
  final MockRideServer _server;

  Future<String> get _user => _session.requireUserId();

  @override
  Future<FareEstimateModel> estimateFare(FareEstimateRequest request) =>
      _simulator(
        () async => FareEstimateModel.fromJson(
          _server.estimate(
            userId: await _user,
            pickup: request.pickup.toEntity(),
            destination: request.destination.toEntity(),
          ),
        ),
      );

  @override
  Future<RideModel> bookRide(BookingRequest request) => _simulator(
    () async => RideModel.fromJson(
      _server.book(userId: await _user, request: request.toJson()),
    ),
  );

  @override
  Future<RideModel> getRide(String rideId) => _simulator(
    () async => RideModel.fromJson(_server.ride(await _user, rideId)),
    latency: const Duration(milliseconds: 300),
  );

  @override
  Future<PagedResponse<RideModel>> getRideHistory({
    required int page,
    required int limit,
    String? status,
  }) => _simulator(() async {
    final rows = _server.ridesFor(await _user, statusFilter: status);
    return PagedResponse(
      items: rows
          .skip((page - 1) * limit)
          .take(limit)
          .map(RideModel.fromJson)
          .toList(),
      page: page,
      limit: limit,
      total: rows.length,
    );
  });

  @override
  Future<RideModel> cancelRide(String rideId, CancelRideRequest request) =>
      _simulator(
        () async => RideModel.fromJson(
          _server.cancel(await _user, rideId, request.reason),
        ),
      );

  @override
  Future<RideModel> rateRide(String rideId, RateRideRequest request) =>
      _simulator(
        () async => RideModel.fromJson(
          _server.rate(await _user, rideId, request.rating, request.comment),
        ),
      );
}
