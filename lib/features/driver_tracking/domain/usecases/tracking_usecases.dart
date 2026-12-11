import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/ride_category.dart';
import '../entities/ride_tracking.dart';
import '../repositories/driver_tracking_repository.dart';

/// Polls a ride's tracking snapshot every [interval] until the ride reaches
/// a terminal status. Failed polls are emitted as errors and polling
/// continues, so a brief network drop recovers on its own.
///
/// Polling is the contract the API offers today; a push channel (WebSocket)
/// could replace this use case without touching the Bloc.
class WatchRideTracking implements StreamUseCase<RideTracking, String> {
  const WatchRideTracking(
    this._repository, {
    this.interval = const Duration(seconds: 2),
  });

  final DriverTrackingRepository _repository;
  final Duration interval;

  @override
  Stream<RideTracking> call(String rideId) {
    late final StreamController<RideTracking> controller;
    Timer? timer;
    var polling = false;

    Future<void> poll() async {
      if (polling || controller.isClosed) return;
      polling = true;
      try {
        final tracking = await _repository.getRideTracking(rideId);
        if (controller.isClosed) return;
        controller.add(tracking);
        if (tracking.status.isTerminal) {
          timer?.cancel();
          await controller.close();
        }
      } on Failure catch (failure) {
        // Emitted as a stream error; polling continues.
        if (!controller.isClosed) controller.addError(failure);
      } finally {
        polling = false;
      }
    }

    controller = StreamController<RideTracking>(
      onListen: () {
        unawaited(poll());
        timer = Timer.periodic(interval, (_) => unawaited(poll()));
      },
      onCancel: () => timer?.cancel(),
    );
    return controller.stream;
  }
}

class NearbyDriversParams extends Equatable {
  const NearbyDriversParams(this.near, {this.category});

  final GeoPoint near;
  final RideCategory? category;

  @override
  List<Object?> get props => [near, category];
}

class GetNearbyDrivers
    implements UseCase<List<NearbyDriver>, NearbyDriversParams> {
  const GetNearbyDrivers(this._repository);

  final DriverTrackingRepository _repository;

  @override
  Future<List<NearbyDriver>> call(NearbyDriversParams params) =>
      _repository.getNearbyDrivers(params.near, category: params.category);
}
