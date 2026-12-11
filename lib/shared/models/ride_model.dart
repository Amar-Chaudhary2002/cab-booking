import 'package:json_annotation/json_annotation.dart';

import '../entities/ride.dart';
import '../enums/app_enums.dart';
import '../enums/ride_category.dart';
import '../enums/ride_status.dart';
import 'driver_model.dart';
import 'json_converters.dart';
import 'place_model.dart';

part 'ride_model.g.dart';

@JsonSerializable()
class FareBreakdownModel {
  const FareBreakdownModel({
    required this.baseFare,
    required this.distanceFare,
    required this.timeFare,
    required this.bookingFee,
    required this.surgeCharge,
    required this.taxes,
    required this.discount,
    required this.total,
  });

  factory FareBreakdownModel.fromJson(Map<String, dynamic> json) =>
      _$FareBreakdownModelFromJson(json);

  factory FareBreakdownModel.fromEntity(FareBreakdown fare) =>
      FareBreakdownModel(
        baseFare: fare.baseFare,
        distanceFare: fare.distanceFare,
        timeFare: fare.timeFare,
        bookingFee: fare.bookingFee,
        surgeCharge: fare.surgeCharge,
        taxes: fare.taxes,
        discount: fare.discount,
        total: fare.total,
      );

  final double baseFare;
  final double distanceFare;
  final double timeFare;
  final double bookingFee;
  final double surgeCharge;
  final double taxes;
  final double discount;
  final double total;

  FareBreakdown toEntity() => FareBreakdown(
    baseFare: baseFare,
    distanceFare: distanceFare,
    timeFare: timeFare,
    bookingFee: bookingFee,
    surgeCharge: surgeCharge,
    taxes: taxes,
    discount: discount,
    total: total,
  );

  Map<String, dynamic> toJson() => _$FareBreakdownModelToJson(this);
}

@JsonSerializable()
class RideModel {
  const RideModel({
    required this.id,
    required this.status,
    required this.category,
    required this.pickup,
    required this.destination,
    required this.fare,
    required this.paymentMethod,
    required this.distanceKm,
    required this.durationMinutes,
    required this.requestedAt,
    this.paymentMethodId,
    this.driver,
    this.rideOtp,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancellationReason,
    this.rating,
  });

  factory RideModel.fromJson(Map<String, dynamic> json) =>
      _$RideModelFromJson(json);

  final String id;
  @RideStatusConverter()
  final RideStatus status;
  @RideCategoryConverter()
  final RideCategory category;
  final PlaceModel pickup;
  final PlaceModel destination;
  final FareBreakdownModel fare;
  @PaymentMethodTypeConverter()
  final PaymentMethodType paymentMethod;
  final String? paymentMethodId;
  final double distanceKm;
  final int durationMinutes;
  final DateTime requestedAt;
  final DriverModel? driver;
  final String? rideOtp;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final int? rating;

  Ride toEntity() => Ride(
    id: id,
    status: status,
    category: category,
    pickup: pickup.toEntity(),
    destination: destination.toEntity(),
    fare: fare.toEntity(),
    paymentMethod: paymentMethod,
    paymentMethodId: paymentMethodId,
    distanceKm: distanceKm,
    durationMinutes: durationMinutes,
    requestedAt: requestedAt,
    driver: driver?.toEntity(),
    rideOtp: rideOtp,
    startedAt: startedAt,
    completedAt: completedAt,
    cancelledAt: cancelledAt,
    cancellationReason: cancellationReason,
    rating: rating,
  );

  Map<String, dynamic> toJson() => _$RideModelToJson(this);
}
