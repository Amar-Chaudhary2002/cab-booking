import 'package:equatable/equatable.dart';

import '../../../../shared/entities/driver.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/enums/ride_status.dart';

/// A snapshot of an active ride. With the mock API, driver positions are
/// simulated.
class RideTracking extends Equatable {
  const RideTracking({
    required this.rideId,
    required this.status,
    required this.progress,
    required this.updatedAt,
    this.driver,
    this.driverLocation,
    this.heading,
    this.etaMinutes,
    this.distanceRemainingKm,
  });

  final String rideId;
  final RideStatus status;
  final Driver? driver;
  final GeoPoint? driverLocation;
  final double? heading;

  /// To pickup while the driver is on the way; to destination during the trip.
  final int? etaMinutes;
  final double? distanceRemainingKm;

  /// 0..1 progress of the current leg.
  final double progress;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    rideId,
    status,
    driver,
    driverLocation,
    heading,
    etaMinutes,
    distanceRemainingKm,
    progress,
    updatedAt,
  ];
}

class NearbyDriver extends Equatable {
  const NearbyDriver({
    required this.id,
    required this.category,
    required this.location,
    required this.heading,
  });

  final String id;
  final RideCategory category;
  final GeoPoint location;
  final double heading;

  @override
  List<Object?> get props => [id, category, location, heading];
}
