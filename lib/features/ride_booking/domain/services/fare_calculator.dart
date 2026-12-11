import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_category.dart';

/// Tariff of one ride category, in rupees.
class FareRates {
  const FareRates({
    required this.baseFare,
    required this.perKm,
    required this.perMinute,
    required this.minimumFare,
    required this.bookingFee,
  });

  final double baseFare;
  final double perKm;
  final double perMinute;

  /// Floor for base + distance + time, before fees, surge and tax.
  final double minimumFare;
  final double bookingFee;
}

/// Computes itemised fares. Pure domain logic: the server supplies route
/// metrics and surge; prices are calculated here.
///
/// total = round(ride charge + surge + booking fee + tax − discount), where
/// ride charge = max(base + km × perKm + min × perMinute, minimum fare),
/// surge = ride charge × (multiplier − 1) and tax = [taxRate] of the
/// pre-discount amount.
class FareCalculator {
  const FareCalculator({this.rates = defaultRates, this.taxRate = 0.05});

  /// Sample tariffs representative of Indian city ride-hailing.
  static const Map<RideCategory, FareRates> defaultRates = {
    RideCategory.bike: FareRates(
      baseFare: 20,
      perKm: 6,
      perMinute: 1,
      minimumFare: 30,
      bookingFee: 5,
    ),
    RideCategory.auto: FareRates(
      baseFare: 30,
      perKm: 11,
      perMinute: 1.5,
      minimumFare: 40,
      bookingFee: 5,
    ),
    RideCategory.mini: FareRates(
      baseFare: 50,
      perKm: 13,
      perMinute: 2,
      minimumFare: 80,
      bookingFee: 10,
    ),
    RideCategory.sedan: FareRates(
      baseFare: 70,
      perKm: 16,
      perMinute: 2.5,
      minimumFare: 110,
      bookingFee: 10,
    ),
    RideCategory.premium: FareRates(
      baseFare: 110,
      perKm: 22,
      perMinute: 3,
      minimumFare: 170,
      bookingFee: 15,
    ),
  };

  final Map<RideCategory, FareRates> rates;

  /// GST on ride services.
  final double taxRate;

  FareBreakdown calculate({
    required RideCategory category,
    required double distanceKm,
    required int durationMinutes,
    double surgeMultiplier = 1,
    double discount = 0,
  }) {
    if (distanceKm < 0 || durationMinutes < 0) {
      throw ArgumentError('Distance and duration must not be negative');
    }
    final r = rates[category]!;
    final base = r.baseFare;
    var distance = distanceKm * r.perKm;
    final time = durationMinutes * r.perMinute;

    // Short trips pay the minimum fare; the top-up shows as distance fare.
    final rideCharge = base + distance + time;
    if (rideCharge < r.minimumFare) distance += r.minimumFare - rideCharge;

    final charge = base + distance + time;
    final surge = charge * (surgeMultiplier < 1 ? 0 : surgeMultiplier - 1);
    final taxes = (charge + surge + r.bookingFee) * taxRate;
    final gross = charge + surge + r.bookingFee + taxes;
    final appliedDiscount = discount.clamp(0, gross).toDouble();

    return FareBreakdown(
      baseFare: _money(base),
      distanceFare: _money(distance),
      timeFare: _money(time),
      bookingFee: _money(r.bookingFee),
      surgeCharge: _money(surge),
      taxes: _money(taxes),
      discount: _money(appliedDiscount),
      total: (gross - appliedDiscount).roundToDouble(),
    );
  }

  static double _money(double value) => (value * 100).round() / 100;
}
