import 'package:equatable/equatable.dart';

import '../enums/app_enums.dart';
import '../enums/ride_category.dart';
import '../enums/ride_status.dart';
import 'driver.dart';
import 'place.dart';

/// Itemised fare in rupees.
class FareBreakdown extends Equatable {
  const FareBreakdown({
    required this.baseFare,
    required this.distanceFare,
    required this.timeFare,
    required this.bookingFee,
    required this.surgeCharge,
    required this.taxes,
    required this.discount,
    required this.total,
  });

  final double baseFare;
  final double distanceFare;
  final double timeFare;
  final double bookingFee;
  final double surgeCharge;
  final double taxes;
  final double discount;
  final double total;

  @override
  List<Object?> get props => [
    baseFare,
    distanceFare,
    timeFare,
    bookingFee,
    surgeCharge,
    taxes,
    discount,
    total,
  ];
}

class Ride extends Equatable {
  const Ride({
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
    this.driver,
    this.paymentMethodId,
    this.rideOtp,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.cancellationReason,
    this.rating,
  });

  final String id;
  final RideStatus status;
  final RideCategory category;
  final Place pickup;
  final Place destination;
  final FareBreakdown fare;
  final PaymentMethodType paymentMethod;
  final String? paymentMethodId;
  final double distanceKm;
  final int durationMinutes;
  final DateTime requestedAt;
  final Driver? driver;

  /// PIN the passenger shares with the driver to start the trip.
  final String? rideOtp;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final int? rating;

  bool get isCompleted => status == RideStatus.rideCompleted;
  bool get isCancelled =>
      status == RideStatus.rideCancelled || status == RideStatus.driverNotFound;

  Ride copyWith({
    RideStatus? status,
    Driver? driver,
    PaymentMethodType? paymentMethod,
    String? paymentMethodId,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    String? cancellationReason,
    int? rating,
  }) {
    return Ride(
      id: id,
      status: status ?? this.status,
      category: category,
      pickup: pickup,
      destination: destination,
      fare: fare,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentMethodId: paymentMethodId ?? this.paymentMethodId,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      requestedAt: requestedAt,
      driver: driver ?? this.driver,
      rideOtp: rideOtp,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      rating: rating ?? this.rating,
    );
  }

  @override
  List<Object?> get props => [
    id,
    status,
    category,
    pickup,
    destination,
    fare,
    paymentMethod,
    paymentMethodId,
    distanceKm,
    durationMinutes,
    requestedAt,
    driver,
    rideOtp,
    startedAt,
    completedAt,
    cancelledAt,
    cancellationReason,
    rating,
  ];
}
