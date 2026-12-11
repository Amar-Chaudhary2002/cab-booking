// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FareBreakdownModel _$FareBreakdownModelFromJson(Map<String, dynamic> json) =>
    FareBreakdownModel(
      baseFare: (json['base_fare'] as num).toDouble(),
      distanceFare: (json['distance_fare'] as num).toDouble(),
      timeFare: (json['time_fare'] as num).toDouble(),
      bookingFee: (json['booking_fee'] as num).toDouble(),
      surgeCharge: (json['surge_charge'] as num).toDouble(),
      taxes: (json['taxes'] as num).toDouble(),
      discount: (json['discount'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
    );

Map<String, dynamic> _$FareBreakdownModelToJson(FareBreakdownModel instance) =>
    <String, dynamic>{
      'base_fare': instance.baseFare,
      'distance_fare': instance.distanceFare,
      'time_fare': instance.timeFare,
      'booking_fee': instance.bookingFee,
      'surge_charge': instance.surgeCharge,
      'taxes': instance.taxes,
      'discount': instance.discount,
      'total': instance.total,
    };

RideModel _$RideModelFromJson(Map<String, dynamic> json) => RideModel(
  id: json['id'] as String,
  status: const RideStatusConverter().fromJson(json['status'] as String),
  category: const RideCategoryConverter().fromJson(json['category'] as String),
  pickup: PlaceModel.fromJson(json['pickup'] as Map<String, dynamic>),
  destination: PlaceModel.fromJson(json['destination'] as Map<String, dynamic>),
  fare: FareBreakdownModel.fromJson(json['fare'] as Map<String, dynamic>),
  paymentMethod: const PaymentMethodTypeConverter().fromJson(
    json['payment_method'] as String,
  ),
  distanceKm: (json['distance_km'] as num).toDouble(),
  durationMinutes: (json['duration_minutes'] as num).toInt(),
  requestedAt: DateTime.parse(json['requested_at'] as String),
  paymentMethodId: json['payment_method_id'] as String?,
  driver: json['driver'] == null
      ? null
      : DriverModel.fromJson(json['driver'] as Map<String, dynamic>),
  rideOtp: json['ride_otp'] as String?,
  startedAt: json['started_at'] == null
      ? null
      : DateTime.parse(json['started_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  cancelledAt: json['cancelled_at'] == null
      ? null
      : DateTime.parse(json['cancelled_at'] as String),
  cancellationReason: json['cancellation_reason'] as String?,
  rating: (json['rating'] as num?)?.toInt(),
);

Map<String, dynamic> _$RideModelToJson(RideModel instance) => <String, dynamic>{
  'id': instance.id,
  'status': const RideStatusConverter().toJson(instance.status),
  'category': const RideCategoryConverter().toJson(instance.category),
  'pickup': instance.pickup.toJson(),
  'destination': instance.destination.toJson(),
  'fare': instance.fare.toJson(),
  'payment_method': const PaymentMethodTypeConverter().toJson(
    instance.paymentMethod,
  ),
  'payment_method_id': ?instance.paymentMethodId,
  'distance_km': instance.distanceKm,
  'duration_minutes': instance.durationMinutes,
  'requested_at': instance.requestedAt.toIso8601String(),
  'driver': ?instance.driver?.toJson(),
  'ride_otp': ?instance.rideOtp,
  'started_at': ?instance.startedAt?.toIso8601String(),
  'completed_at': ?instance.completedAt?.toIso8601String(),
  'cancelled_at': ?instance.cancelledAt?.toIso8601String(),
  'cancellation_reason': ?instance.cancellationReason,
  'rating': ?instance.rating,
};
