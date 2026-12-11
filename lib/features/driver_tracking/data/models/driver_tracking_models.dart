import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/enums/ride_status.dart';
import '../../../../shared/models/driver_model.dart';
import '../../../../shared/models/geo_point_model.dart';
import '../../../../shared/models/json_converters.dart';

part 'driver_tracking_models.g.dart';

/// Item of `GET /drivers/nearby`: anonymous position only.
@JsonSerializable()
class NearbyDriverModel {
  const NearbyDriverModel({
    required this.id,
    required this.category,
    required this.location,
    required this.heading,
  });

  factory NearbyDriverModel.fromJson(Map<String, dynamic> json) =>
      _$NearbyDriverModelFromJson(json);

  final String id;
  @RideCategoryConverter()
  final RideCategory category;
  final GeoPointModel location;

  /// Degrees clockwise from north.
  final double heading;

  Map<String, dynamic> toJson() => _$NearbyDriverModelToJson(this);
}

/// Response of `GET /rides/{id}/tracking`: a snapshot polled by the client.
@JsonSerializable()
class RideTrackingModel {
  const RideTrackingModel({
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

  factory RideTrackingModel.fromJson(Map<String, dynamic> json) =>
      _$RideTrackingModelFromJson(json);

  final String rideId;
  @RideStatusConverter()
  final RideStatus status;
  final DriverModel? driver;
  final GeoPointModel? driverLocation;
  final double? heading;

  /// To pickup while arriving, to destination during the trip.
  final int? etaMinutes;
  final double? distanceRemainingKm;

  /// 0..1 progress of the current leg.
  final double progress;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => _$RideTrackingModelToJson(this);
}
