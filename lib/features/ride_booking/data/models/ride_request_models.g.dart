// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_request_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FareEstimateRequest _$FareEstimateRequestFromJson(Map<String, dynamic> json) =>
    FareEstimateRequest(
      pickup: GeoPointModel.fromJson(json['pickup'] as Map<String, dynamic>),
      destination: GeoPointModel.fromJson(
        json['destination'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$FareEstimateRequestToJson(
  FareEstimateRequest instance,
) => <String, dynamic>{
  'pickup': instance.pickup.toJson(),
  'destination': instance.destination.toJson(),
};

CategoryAvailabilityModel _$CategoryAvailabilityModelFromJson(
  Map<String, dynamic> json,
) => CategoryAvailabilityModel(
  category: const RideCategoryConverter().fromJson(json['category'] as String),
  etaMinutes: (json['eta_minutes'] as num).toInt(),
  available: json['available'] as bool,
);

Map<String, dynamic> _$CategoryAvailabilityModelToJson(
  CategoryAvailabilityModel instance,
) => <String, dynamic>{
  'category': const RideCategoryConverter().toJson(instance.category),
  'eta_minutes': instance.etaMinutes,
  'available': instance.available,
};

FareEstimateModel _$FareEstimateModelFromJson(Map<String, dynamic> json) =>
    FareEstimateModel(
      estimateId: json['estimate_id'] as String,
      distanceKm: (json['distance_km'] as num).toDouble(),
      durationMinutes: (json['duration_minutes'] as num).toInt(),
      surgeMultiplier: (json['surge_multiplier'] as num).toDouble(),
      route: (json['route'] as List<dynamic>)
          .map((e) => GeoPointModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      options: (json['options'] as List<dynamic>)
          .map(
            (e) =>
                CategoryAvailabilityModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );

Map<String, dynamic> _$FareEstimateModelToJson(FareEstimateModel instance) =>
    <String, dynamic>{
      'estimate_id': instance.estimateId,
      'distance_km': instance.distanceKm,
      'duration_minutes': instance.durationMinutes,
      'surge_multiplier': instance.surgeMultiplier,
      'route': instance.route.map((e) => e.toJson()).toList(),
      'options': instance.options.map((e) => e.toJson()).toList(),
      'expires_at': instance.expiresAt.toIso8601String(),
    };

BookingRequest _$BookingRequestFromJson(
  Map<String, dynamic> json,
) => BookingRequest(
  estimateId: json['estimate_id'] as String,
  pickup: PlaceModel.fromJson(json['pickup'] as Map<String, dynamic>),
  destination: PlaceModel.fromJson(json['destination'] as Map<String, dynamic>),
  category: const RideCategoryConverter().fromJson(json['category'] as String),
  paymentMethod: const PaymentMethodTypeConverter().fromJson(
    json['payment_method'] as String,
  ),
  paymentMethodId: json['payment_method_id'] as String,
  quotedFare: FareBreakdownModel.fromJson(
    json['quoted_fare'] as Map<String, dynamic>,
  ),
);

Map<String, dynamic> _$BookingRequestToJson(BookingRequest instance) =>
    <String, dynamic>{
      'estimate_id': instance.estimateId,
      'pickup': instance.pickup.toJson(),
      'destination': instance.destination.toJson(),
      'category': const RideCategoryConverter().toJson(instance.category),
      'payment_method': const PaymentMethodTypeConverter().toJson(
        instance.paymentMethod,
      ),
      'payment_method_id': instance.paymentMethodId,
      'quoted_fare': instance.quotedFare.toJson(),
    };

CancelRideRequest _$CancelRideRequestFromJson(Map<String, dynamic> json) =>
    CancelRideRequest(reason: json['reason'] as String);

Map<String, dynamic> _$CancelRideRequestToJson(CancelRideRequest instance) =>
    <String, dynamic>{'reason': instance.reason};

RateRideRequest _$RateRideRequestFromJson(Map<String, dynamic> json) =>
    RateRideRequest(
      rating: (json['rating'] as num).toInt(),
      comment: json['comment'] as String?,
    );

Map<String, dynamic> _$RateRideRequestToJson(RateRideRequest instance) =>
    <String, dynamic>{'rating': instance.rating, 'comment': ?instance.comment};
