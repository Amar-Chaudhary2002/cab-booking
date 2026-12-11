// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_tracking_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NearbyDriverModel _$NearbyDriverModelFromJson(
  Map<String, dynamic> json,
) => NearbyDriverModel(
  id: json['id'] as String,
  category: const RideCategoryConverter().fromJson(json['category'] as String),
  location: GeoPointModel.fromJson(json['location'] as Map<String, dynamic>),
  heading: (json['heading'] as num).toDouble(),
);

Map<String, dynamic> _$NearbyDriverModelToJson(NearbyDriverModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'category': const RideCategoryConverter().toJson(instance.category),
      'location': instance.location.toJson(),
      'heading': instance.heading,
    };

RideTrackingModel _$RideTrackingModelFromJson(Map<String, dynamic> json) =>
    RideTrackingModel(
      rideId: json['ride_id'] as String,
      status: const RideStatusConverter().fromJson(json['status'] as String),
      progress: (json['progress'] as num).toDouble(),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      driver: json['driver'] == null
          ? null
          : DriverModel.fromJson(json['driver'] as Map<String, dynamic>),
      driverLocation: json['driver_location'] == null
          ? null
          : GeoPointModel.fromJson(
              json['driver_location'] as Map<String, dynamic>,
            ),
      heading: (json['heading'] as num?)?.toDouble(),
      etaMinutes: (json['eta_minutes'] as num?)?.toInt(),
      distanceRemainingKm: (json['distance_remaining_km'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$RideTrackingModelToJson(RideTrackingModel instance) =>
    <String, dynamic>{
      'ride_id': instance.rideId,
      'status': const RideStatusConverter().toJson(instance.status),
      'driver': ?instance.driver?.toJson(),
      'driver_location': ?instance.driverLocation?.toJson(),
      'heading': ?instance.heading,
      'eta_minutes': ?instance.etaMinutes,
      'distance_remaining_km': ?instance.distanceRemainingKm,
      'progress': instance.progress,
      'updated_at': instance.updatedAt.toIso8601String(),
    };
