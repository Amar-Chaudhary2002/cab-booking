import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/error/result.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/driver_tracking/domain/entities/ride_tracking.dart';
import 'package:ryvo_passenger/features/driver_tracking/domain/usecases/tracking_usecases.dart';
import 'package:ryvo_passenger/features/payments/domain/usecases/payment_usecases.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/entities/ride_page.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/repositories/ride_repository.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/usecases/ride_usecases.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_details_cubit.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_history_cubit.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_selection_cubit.dart';
import 'package:ryvo_passenger/shared/entities/ride.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';
import 'package:ryvo_passenger/shared/enums/ride_status.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/ride_helpers.dart';
import '../../helpers/test_app.dart';

void main() {
  late RideClock clock;

  setUp(() async {
    await setUpTestDependencies();
    clock = RideClock();
    await signIn();
  });
  tearDown(sl.reset);

  Future<Ride> book({RideCategory category = RideCategory.mini}) async =>
      (await sl<BookRide>()(await bookingDraft(category: category)))
          .valueOrNull!;

  group('fare estimate', () {
    test(
      'prices every category, cheapest first, with a recommendation',
      () async {
        final estimate = (await sl<EstimateFare>()(
          EstimateFareParams(pickup: koramangala, destination: indiranagar),
        )).valueOrNull!;
        expect(estimate.options.map((o) => o.category), RideCategory.values);
        expect(estimate.options.every((o) => o.available), isTrue);
        expect(estimate.route.distanceKm, greaterThan(3));
        expect(estimate.recommended, isNotNull);
        final totals = estimate.options.map((o) => o.fare.total).toList();
        expect(totals, List<double>.of(totals)..sort());
      },
    );

    test('pickup and drop-off must be apart', () async {
      final result = await sl<EstimateFare>()(
        EstimateFareParams(pickup: koramangala, destination: koramangala),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
    });

    test('bikes are unavailable for very long trips', () async {
      final estimate = (await sl<EstimateFare>()(
        EstimateFareParams(
          pickup: catalogPlace('plc_ecity'),
          destination: catalogPlace('plc_airport'),
        ),
      )).valueOrNull!;
      expect(estimate.option(RideCategory.bike)!.available, isFalse);
      expect(estimate.recommended!.category, isNot(RideCategory.bike));
    });
  });

  group('simulated ride timeline', () {
    test('walks every status in order as time passes', () async {
      final ride = await book();
      final repository = sl<RideRepository>();
      final seen = <RideStatus>[ride.status];
      for (var s = 0; s < 120; s += 2) {
        clock.advance(const Duration(seconds: 2));
        final status = (await repository.getRide(ride.id)).valueOrNull!.status;
        if (status != seen.last) seen.add(status);
      }
      expect(seen, [
        RideStatus.searching,
        RideStatus.driverAssigned,
        RideStatus.driverArriving,
        RideStatus.driverArrived,
        RideStatus.rideStarted,
        RideStatus.rideCompleted,
      ]);
    });

    test(
      'tracking reports the driver approaching, then the trip progress',
      () async {
        final ride = await book();
        final watch = WatchRideTracking(
          sl(),
          interval: const Duration(milliseconds: 5),
        );

        clock.advance(const Duration(seconds: 12));
        final approaching = await watch(ride.id).first;
        final early = approaching.valueOrNull!;
        expect(early.status, RideStatus.driverArriving);
        expect(early.driver, isNotNull);
        expect(early.etaMinutes, isNotNull);

        clock.advance(const Duration(seconds: 30));
        final onTrip = (await watch(ride.id).first).valueOrNull!;
        expect(onTrip.status, RideStatus.rideStarted);

        clock.advance(const Duration(seconds: 10));
        final later = (await watch(ride.id).first).valueOrNull!;
        expect(later.progress, greaterThan(onTrip.progress));
      },
    );

    test('tracking stops by itself once the ride ends', () async {
      final ride = await book();
      clock.advance(const Duration(minutes: 5));
      final updates = await WatchRideTracking(
        sl(),
        interval: const Duration(milliseconds: 5),
      )(ride.id).toList();
      expect(updates, hasLength(1));
      expect(updates.single.valueOrNull!.status, RideStatus.rideCompleted);
    });

    test('a failed poll is reported and polling carries on', () async {
      final ride = await book();
      failNextApiCalls();
      final updates = await WatchRideTracking(
        sl(),
        interval: const Duration(milliseconds: 5),
      )(ride.id).take(2).toList();
      expect(updates.first, isA<Err<RideTracking>>());
      expect(updates.last, isA<Ok<RideTracking>>());
    });

    test('a ride can be paid only once', () async {
      final ride = await book();
      clock.advance(const Duration(minutes: 5));
      final completed = (await sl<GetRide>()(ride.id)).valueOrNull!;

      PayForRideParams params() => PayForRideParams(
        rideId: ride.id,
        paymentMethodId: completed.paymentMethodId!,
        amount: completed.fare.total,
      );
      expect((await sl<PayForRide>()(params())).isOk, isTrue);
      final again = await sl<PayForRide>()(params());
      expect((again.failureOrNull! as BusinessFailure).code, 'ALREADY_PAID');
    });

    test('rating checks the ride is finished and the stars are 1–5', () async {
      final ride = await book();
      final early = await sl<RateRide>()(
        RateRideParams(rideId: ride.id, rating: 5),
      );
      expect(early.isErr, isTrue);

      clock.advance(const Duration(minutes: 5));
      final invalid = await sl<RateRide>()(
        RateRideParams(rideId: ride.id, rating: 6),
      );
      expect(invalid.failureOrNull, isA<ValidationFailure>());
      final rated = await sl<RateRide>()(
        RateRideParams(rideId: ride.id, rating: 4, comment: 'Good'),
      );
      expect(rated.valueOrNull!.rating, 4);
    });
  });

  group('RideSelectionCubit', () {
    test(
      'prefers the planned category, falls back to the recommendation',
      () async {
        final cubit = sl<RideSelectionCubit>();
        addTearDown(cubit.close);

        await cubit.load(
          pickup: koramangala,
          destination: indiranagar,
          preferred: RideCategory.sedan,
        );
        expect(cubit.state.status, StateStatus.success);
        expect(cubit.state.selected, RideCategory.sedan);
        expect(cubit.state.nearbyDrivers, isNotEmpty);

        cubit.select(RideCategory.auto);
        expect(cubit.state.selectedOption!.category, RideCategory.auto);

        await cubit.load(
          pickup: catalogPlace('plc_ecity'),
          destination: catalogPlace('plc_airport'),
          preferred: RideCategory.bike,
        );
        expect(cubit.state.selected, isNot(RideCategory.bike));
        cubit.select(RideCategory.bike); // unavailable: ignored
        expect(cubit.state.selected, isNot(RideCategory.bike));
      },
    );

    test('shows an error and recovers on refresh', () async {
      final cubit = sl<RideSelectionCubit>();
      addTearDown(cubit.close);
      failNextApiCalls(2);

      await cubit.load(pickup: koramangala, destination: indiranagar);
      expect(cubit.state.status, StateStatus.failure);

      await cubit.refresh();
      expect(cubit.state.status, StateStatus.success);
    });
  });

  group('ride history', () {
    test('demo history is split into completed and cancelled', () async {
      final completed = sl<RideHistoryCubit>(
        param1: RideHistoryFilter.completed,
      );
      final cancelled = sl<RideHistoryCubit>(
        param1: RideHistoryFilter.cancelled,
      );
      addTearDown(completed.close);
      addTearDown(cancelled.close);

      await completed.load();
      await cancelled.load();
      expect(completed.state.rides, hasLength(2));
      expect(completed.state.rides.every((r) => r.isCompleted), isTrue);
      expect(cancelled.state.rides, hasLength(1));
      expect(cancelled.state.rides.single.cancellationReason, isNotNull);
    });

    test('a finished trip shows up in history; newest first', () async {
      final ride = await book();
      clock.advance(const Duration(minutes: 5));
      final cubit = sl<RideHistoryCubit>(param1: RideHistoryFilter.completed);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.rides.first.id, ride.id);
      expect(cubit.state.rides, hasLength(3));
    });

    test('no-driver requests count as cancelled', () async {
      clock.controls.forceNoDriverNext();
      final ride = await book();
      clock.advance(const Duration(seconds: 15));
      final cubit = sl<RideHistoryCubit>(param1: RideHistoryFilter.cancelled);
      addTearDown(cubit.close);

      await cubit.load();
      final found = cubit.state.rides.firstWhere((r) => r.id == ride.id);
      expect(found.status, RideStatus.driverNotFound);
    });

    test('a new user has an empty history', () async {
      await signInNewUser();
      final cubit = sl<RideHistoryCubit>(param1: RideHistoryFilter.completed);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, StateStatus.empty);
    });
  });

  group('RideDetailsCubit', () {
    test('loads a ride and rates it', () async {
      final ride = await book();
      clock.advance(const Duration(minutes: 5));
      final cubit = sl<RideDetailsCubit>(param1: ride.id);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.ride!.driver, isNotNull);
      expect(cubit.state.ride!.completedAt, isNotNull);

      expect(await cubit.rate(5), isNull);
      expect(cubit.state.ride!.rating, 5);
    });

    test('an unknown ride shows an error', () async {
      final cubit = sl<RideDetailsCubit>(param1: 'ride_missing');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.status, StateStatus.failure);
    });
  });
}
