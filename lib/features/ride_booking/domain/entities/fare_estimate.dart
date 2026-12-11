import 'package:equatable/equatable.dart';

import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../payments/domain/entities/payment_method.dart';

/// Availability of one category, as reported by the server.
class CategoryAvailability extends Equatable {
  const CategoryAvailability({
    required this.category,
    required this.etaMinutes,
    required this.available,
  });

  final RideCategory category;
  final int etaMinutes;
  final bool available;

  @override
  List<Object?> get props => [category, etaMinutes, available];
}

/// Route metrics and demand returned by the estimate endpoint.
class RouteEstimate extends Equatable {
  const RouteEstimate({
    required this.estimateId,
    required this.distanceKm,
    required this.durationMinutes,
    required this.surgeMultiplier,
    required this.route,
    required this.availability,
    required this.expiresAt,
  });

  final String estimateId;
  final double distanceKm;
  final int durationMinutes;
  final double surgeMultiplier;
  final List<GeoPoint> route;
  final List<CategoryAvailability> availability;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [
    estimateId,
    distanceKm,
    durationMinutes,
    surgeMultiplier,
    route,
    availability,
    expiresAt,
  ];
}

/// A bookable ride type with its computed fare.
class RideOption extends Equatable {
  const RideOption({
    required this.category,
    required this.etaMinutes,
    required this.available,
    required this.fare,
  });

  final RideCategory category;
  final int etaMinutes;
  final bool available;
  final FareBreakdown fare;

  @override
  List<Object?> get props => [category, etaMinutes, available, fare];
}

class FareEstimate extends Equatable {
  const FareEstimate({required this.route, required this.options});

  final RouteEstimate route;
  final List<RideOption> options;

  bool get hasSurge => route.surgeMultiplier > 1;

  bool isExpired(DateTime now) => !now.isBefore(route.expiresAt);

  RideOption? option(RideCategory category) =>
      options.where((o) => o.category == category).firstOrNull;

  /// Cheapest available option, used when nothing is preselected.
  RideOption? get recommended {
    final available = options.where((o) => o.available).toList()
      ..sort((a, b) => a.fare.total.compareTo(b.fare.total));
    return available.firstOrNull;
  }

  @override
  List<Object?> get props => [route, options];
}

/// Everything needed to book: chosen on the selection screen, reviewed on
/// the confirmation screen.
class BookingDraft extends Equatable {
  const BookingDraft({
    required this.pickup,
    required this.destination,
    required this.estimate,
    required this.option,
    required this.paymentMethod,
  });

  final Place pickup;
  final Place destination;
  final FareEstimate estimate;
  final RideOption option;
  final PaymentMethod paymentMethod;

  BookingDraft withPaymentMethod(PaymentMethod method) => BookingDraft(
    pickup: pickup,
    destination: destination,
    estimate: estimate,
    option: option,
    paymentMethod: method,
  );

  @override
  List<Object?> get props => [
    pickup,
    destination,
    estimate,
    option,
    paymentMethod,
  ];
}
