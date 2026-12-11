import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/models/geo_point_model.dart';
import '../../../../shared/models/json_converters.dart';
import '../../../../shared/models/place_model.dart';
import '../../../../shared/models/ride_model.dart';

part 'ride_request_models.g.dart';

/// `POST /rides/estimate`
@JsonSerializable()
class FareEstimateRequest {
  const FareEstimateRequest({required this.pickup, required this.destination});

  factory FareEstimateRequest.fromJson(Map<String, dynamic> json) =>
      _$FareEstimateRequestFromJson(json);

  final GeoPointModel pickup;
  final GeoPointModel destination;

  Map<String, dynamic> toJson() => _$FareEstimateRequestToJson(this);
}

/// Per-category availability returned with an estimate.
@JsonSerializable()
class CategoryAvailabilityModel {
  const CategoryAvailabilityModel({
    required this.category,
    required this.etaMinutes,
    required this.available,
  });

  factory CategoryAvailabilityModel.fromJson(Map<String, dynamic> json) =>
      _$CategoryAvailabilityModelFromJson(json);

  @RideCategoryConverter()
  final RideCategory category;

  /// Minutes until the nearest driver of this category could arrive.
  final int etaMinutes;
  final bool available;

  Map<String, dynamic> toJson() => _$CategoryAvailabilityModelToJson(this);
}

/// Response of `POST /rides/estimate`.
///
/// The server supplies route metrics and demand (surge). Fares themselves are
/// computed by the domain `FareCalculator` from these inputs.
@JsonSerializable()
class FareEstimateModel {
  const FareEstimateModel({
    required this.estimateId,
    required this.distanceKm,
    required this.durationMinutes,
    required this.surgeMultiplier,
    required this.route,
    required this.options,
    required this.expiresAt,
  });

  factory FareEstimateModel.fromJson(Map<String, dynamic> json) =>
      _$FareEstimateModelFromJson(json);

  final String estimateId;
  final double distanceKm;
  final int durationMinutes;
  final double surgeMultiplier;

  /// Ordered polyline from pickup to destination.
  final List<GeoPointModel> route;
  final List<CategoryAvailabilityModel> options;
  final DateTime expiresAt;

  Map<String, dynamic> toJson() => _$FareEstimateModelToJson(this);
}

/// `POST /rides/book`
@JsonSerializable()
class BookingRequest {
  const BookingRequest({
    required this.estimateId,
    required this.pickup,
    required this.destination,
    required this.category,
    required this.paymentMethod,
    required this.paymentMethodId,
    required this.quotedFare,
  });

  factory BookingRequest.fromJson(Map<String, dynamic> json) =>
      _$BookingRequestFromJson(json);

  final String estimateId;
  final PlaceModel pickup;
  final PlaceModel destination;
  @RideCategoryConverter()
  final RideCategory category;
  @PaymentMethodTypeConverter()
  final PaymentMethodType paymentMethod;
  final String paymentMethodId;

  /// Fare shown to the passenger; the server re-validates it.
  final FareBreakdownModel quotedFare;

  Map<String, dynamic> toJson() => _$BookingRequestToJson(this);
}

/// `POST /rides/{id}/cancel`
@JsonSerializable()
class CancelRideRequest {
  const CancelRideRequest({required this.reason});

  factory CancelRideRequest.fromJson(Map<String, dynamic> json) =>
      _$CancelRideRequestFromJson(json);

  final String reason;

  Map<String, dynamic> toJson() => _$CancelRideRequestToJson(this);
}

/// `POST /rides/{id}/rating`
@JsonSerializable()
class RateRideRequest {
  const RateRideRequest({required this.rating, this.comment});

  factory RateRideRequest.fromJson(Map<String, dynamic> json) =>
      _$RateRideRequestFromJson(json);

  final int rating;
  final String? comment;

  Map<String, dynamic> toJson() => _$RateRideRequestToJson(this);
}
