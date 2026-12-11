import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/entities/fare_estimate.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/entities/ride_lifecycle.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/services/fare_calculator.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/usecases/ride_usecases.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';
import 'package:ryvo_passenger/shared/enums/ride_status.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/ride_helpers.dart';
import '../../helpers/test_app.dart';

void main() {
  group('FareCalculator', () {
    const calculator = FareCalculator();

    test('itemises a normal mini fare', () {
      // 50 base + 10 km × 13 + 30 min × 2 = 240; fee 10; GST 5% of 250.
      final fare = calculator.calculate(
        category: RideCategory.mini,
        distanceKm: 10,
        durationMinutes: 30,
      );
      expect(fare.baseFare, 50);
      expect(fare.distanceFare, 130);
      expect(fare.timeFare, 60);
      expect(fare.bookingFee, 10);
      expect(fare.surgeCharge, 0);
      expect(fare.taxes, 12.5);
      expect(fare.total, 263);
    });

    test('short trips pay the minimum fare, shown as distance', () {
      // Bike: 20 + 0.5 × 6 + 2 × 1 = 25 < 30 minimum.
      final fare = calculator.calculate(
        category: RideCategory.bike,
        distanceKm: 0.5,
        durationMinutes: 2,
      );
      expect(fare.baseFare + fare.distanceFare + fare.timeFare, 30);
      expect(fare.distanceFare, 8);
      expect(fare.total, 37); // 30 + 5 fee + 1.75 GST
    });

    test('surge applies to the ride charge and is taxed', () {
      final fare = calculator.calculate(
        category: RideCategory.mini,
        distanceKm: 10,
        durationMinutes: 30,
        surgeMultiplier: 1.25,
      );
      expect(fare.surgeCharge, 60);
      expect(fare.taxes, 15.5);
      expect(fare.total, 326);
    });

    test('discount reduces the total but never below zero', () {
      final normal = calculator.calculate(
        category: RideCategory.auto,
        distanceKm: 4,
        durationMinutes: 12,
      );
      final discounted = calculator.calculate(
        category: RideCategory.auto,
        distanceKm: 4,
        durationMinutes: 12,
        discount: 25,
      );
      expect(discounted.total, normal.total - 25);
      expect(
        calculator
            .calculate(
              category: RideCategory.auto,
              distanceKm: 4,
              durationMinutes: 12,
              discount: 10000,
            )
            .total,
        0,
      );
    });

    test('pricier categories cost more for the same trip', () {
      final totals = [
        for (final category in RideCategory.values)
          calculator
              .calculate(category: category, distanceKm: 8, durationMinutes: 25)
              .total,
      ];
      expect(totals, List<double>.of(totals)..sort());
    });

    test('rejects negative inputs', () {
      expect(
        () => calculator.calculate(
          category: RideCategory.mini,
          distanceKm: -1,
          durationMinutes: 5,
        ),
        throwsArgumentError,
      );
    });
  });

  group('RideLifecycle', () {
    test('moves forward along the main path, skipping is allowed', () {
      expect(
        RideLifecycle.canTransition(
          RideStatus.searching,
          RideStatus.driverAssigned,
        ),
        isTrue,
      );
      expect(
        RideLifecycle.canTransition(
          RideStatus.searching,
          RideStatus.rideStarted,
        ),
        isTrue,
      );
    });

    test('never moves backwards or out of a terminal state', () {
      expect(
        RideLifecycle.canTransition(
          RideStatus.rideStarted,
          RideStatus.driverArriving,
        ),
        isFalse,
      );
      for (final terminal in [
        RideStatus.rideCompleted,
        RideStatus.rideCancelled,
        RideStatus.driverNotFound,
      ]) {
        expect(
          RideLifecycle.canTransition(terminal, RideStatus.searching),
          isFalse,
        );
      }
    });

    test('cancellation only before the trip starts', () {
      expect(
        RideLifecycle.canTransition(
          RideStatus.driverArrived,
          RideStatus.rideCancelled,
        ),
        isTrue,
      );
      expect(
        RideLifecycle.canTransition(
          RideStatus.rideStarted,
          RideStatus.rideCancelled,
        ),
        isFalse,
      );
    });

    test('no-driver only while searching', () {
      expect(
        RideLifecycle.canTransition(
          RideStatus.searching,
          RideStatus.driverNotFound,
        ),
        isTrue,
      );
      expect(
        RideLifecycle.canTransition(
          RideStatus.driverAssigned,
          RideStatus.driverNotFound,
        ),
        isFalse,
      );
    });
  });

  group('BookRide', () {
    setUp(() async {
      await setUpTestDependencies();
      RideClock();
      await signIn();
    });
    tearDown(sl.reset);

    Future<Failure?> book(BookingDraft draft, {DateTime? now}) async {
      final useCase = now == null
          ? sl<BookRide>()
          : BookRide(sl(), sl(), now: () => now);
      return (await useCase(draft)).failureOrNull;
    }

    test('books a valid draft', () async {
      expect(await book(await bookingDraft()), isNull);
    });

    test('rejects an expired estimate', () async {
      final failure = await book(
        await bookingDraft(),
        now: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(failure, isA<BusinessFailure>());
      expect((failure! as BusinessFailure).code, 'ESTIMATE_EXPIRED');
    });

    test('rejects wallet payment above the balance', () async {
      // The demo wallet holds ₹284; premium across town costs more.
      final failure = await book(
        await bookingDraft(
          category: RideCategory.premium,
          payWith: PaymentMethodType.wallet,
          destination: catalogPlace('plc_airport'),
        ),
      );
      expect((failure! as BusinessFailure).code, 'INSUFFICIENT_BALANCE');
    });

    test('only one ride at a time', () async {
      expect(await book(await bookingDraft()), isNull);
      final failure = await book(await bookingDraft());
      expect((failure! as BusinessFailure).code, 'RIDE_IN_PROGRESS');
    });
  });
}
