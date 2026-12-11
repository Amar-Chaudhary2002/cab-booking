import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/error/result.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/features/driver_tracking/domain/entities/ride_tracking.dart';
import 'package:ryvo_passenger/features/driver_tracking/domain/usecases/tracking_usecases.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/bloc/ride_bloc.dart';
import 'package:ryvo_passenger/features/wallet/domain/usecases/wallet_usecases.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';
import 'package:ryvo_passenger/shared/enums/ride_status.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/ride_helpers.dart';
import '../../helpers/test_app.dart';

class _MockWatchRideTracking extends Mock implements WatchRideTracking {}

RideBloc _buildBloc({WatchRideTracking? watch}) => RideBloc(
  bookRide: sl(),
  estimateFare: sl(),
  getRide: sl(),
  getActiveRide: sl(),
  cancelRide: sl(),
  rateRide: sl(),
  payForRide: sl(),
  watchTracking:
      watch ??
      WatchRideTracking(sl(), interval: const Duration(milliseconds: 10)),
);

/// The current state if it already matches, else the next one that does.
Future<RideState> _until(RideBloc bloc, bool Function(RideState) test) {
  if (test(bloc.state)) return Future.value(bloc.state);
  return bloc.stream.firstWhere(test).timeout(const Duration(seconds: 5));
}

RideTracking _snapshot(String rideId, RideStatus status) => RideTracking(
  rideId: rideId,
  status: status,
  progress: 0,
  updatedAt: DateTime.now(),
);

void main() {
  late RideClock clock;

  setUp(() async {
    await setUpTestDependencies();
    clock = RideClock();
    await signIn();
  });
  tearDown(sl.reset);

  group('with the simulated backend', () {
    test(
      'happy path: search → driver → trip → completed → paid → rated',
      () async {
        final bloc = _buildBloc();
        addTearDown(bloc.close);

        bloc.add(RideBookingSubmitted(await bookingDraft()));
        var state = await _until(bloc, (s) => s.phase == RidePhase.active);
        expect(state.ride!.status, RideStatus.searching);
        expect(state.ride!.rideOtp, hasLength(4));

        clock.advance(const Duration(seconds: 9));
        state = await _until(
          bloc,
          (s) => s.ride?.status == RideStatus.driverArriving,
        );
        expect(state.ride!.driver, isNotNull);
        expect(state.tracking!.driverLocation, isNotNull);

        clock.advance(const Duration(seconds: 30));
        await _until(bloc, (s) => s.ride?.status == RideStatus.rideStarted);

        clock.advance(const Duration(minutes: 2));
        state = await _until(bloc, (s) => s.payment == RidePaymentStatus.paid);
        expect(state.phase, RidePhase.completed);
        expect(state.ride!.status, RideStatus.rideCompleted);
        expect(state.paymentResult!.isSuccessful, isTrue);

        bloc.add(const RideRatingSubmitted(rating: 5, comment: 'Smooth ride'));
        state = await _until(
          bloc,
          (s) => s.rating == RideRatingStatus.submitted,
        );
        expect(state.ride!.rating, 5);

        bloc.add(const RideDismissed());
        state = await _until(bloc, (s) => s.phase == RidePhase.idle);
        expect(state.ride, isNull);
      },
    );

    test('wallet payment debits the fare from the balance', () async {
      final before = (await sl<GetWalletBalance>()()).valueOrNull!.amount;
      final draft = await bookingDraft(
        category: RideCategory.bike,
        payWith: PaymentMethodType.wallet,
      );
      final bloc = _buildBloc();
      addTearDown(bloc.close);

      bloc.add(RideBookingSubmitted(draft));
      await _until(bloc, (s) => s.phase == RidePhase.active);
      clock.advance(const Duration(minutes: 5));
      final state = await _until(
        bloc,
        (s) => s.payment == RidePaymentStatus.paid,
      );

      final after = (await sl<GetWalletBalance>()()).valueOrNull!.amount;
      expect(after, closeTo(before - state.ride!.fare.total, 0.01));
    });

    test('no driver found, then retry books a new request', () async {
      clock.controls.forceNoDriverNext();
      final bloc = _buildBloc();
      addTearDown(bloc.close);

      bloc.add(RideBookingSubmitted(await bookingDraft()));
      final first = await _until(bloc, (s) => s.phase == RidePhase.active);
      clock.advance(const Duration(seconds: 11));
      var state = await _until(bloc, (s) => s.phase == RidePhase.noDriver);
      expect(state.ride!.status, RideStatus.driverNotFound);
      expect(state.draft, isNotNull);

      bloc.add(const RideRetryRequested());
      state = await _until(
        bloc,
        (s) => s.phase == RidePhase.active && s.ride!.id != first.ride!.id,
      );
      expect(state.ride!.status, RideStatus.searching);
      expect(state.ride!.category, RideCategory.mini);
    });

    test('cancel while the driver is on the way', () async {
      final bloc = _buildBloc();
      addTearDown(bloc.close);

      bloc.add(RideBookingSubmitted(await bookingDraft()));
      await _until(bloc, (s) => s.phase == RidePhase.active);
      clock.advance(const Duration(seconds: 10));
      await _until(bloc, (s) => s.ride?.driver != null);

      bloc.add(const RideCancelRequested('Changed my plans'));
      final state = await _until(bloc, (s) => s.phase == RidePhase.cancelled);
      expect(state.ride!.status, RideStatus.rideCancelled);
      expect(state.ride!.cancellationReason, 'Changed my plans');
    });

    test('cannot cancel once the trip has started', () async {
      final bloc = _buildBloc();
      addTearDown(bloc.close);

      bloc.add(RideBookingSubmitted(await bookingDraft()));
      await _until(bloc, (s) => s.phase == RidePhase.active);
      clock.advance(const Duration(seconds: 40));
      await _until(bloc, (s) => s.ride?.status == RideStatus.rideStarted);

      bloc.add(const RideCancelRequested('Changed my plans'));
      final state = await _until(bloc, (s) => s.actionError != null);
      expect(state.phase, RidePhase.active);
      expect(state.isCancelling, isFalse);
    });

    test('a failed booking keeps the draft and reports why', () async {
      final bloc = _buildBloc();
      addTearDown(bloc.close);
      final draft = await bookingDraft();
      sl<MockApiSimulator>().failNext(MockFault.network);

      bloc.add(RideBookingSubmitted(draft));
      final state = await _until(bloc, (s) => s.bookingFailure != null);
      expect(state.phase, RidePhase.idle);
      expect(state.draft, draft);
      expect(state.bookingFailure, isA<NetworkFailure>());
    });

    test('resume restores a ride still in progress', () async {
      final first = _buildBloc();
      first.add(RideBookingSubmitted(await bookingDraft()));
      final booked = await _until(first, (s) => s.phase == RidePhase.active);
      await first.close(); // e.g. the app was restarted

      final bloc = _buildBloc();
      addTearDown(bloc.close);
      bloc.add(const RideResumeRequested());
      final state = await _until(bloc, (s) => s.phase == RidePhase.active);
      expect(state.ride!.id, booked.ride!.id);
    });

    test('session reset drops the ride', () async {
      final bloc = _buildBloc();
      addTearDown(bloc.close);
      bloc.add(RideBookingSubmitted(await bookingDraft()));
      await _until(bloc, (s) => s.phase == RidePhase.active);

      bloc.add(const RideSessionReset());
      final state = await _until(bloc, (s) => s.phase == RidePhase.idle);
      expect(state.ride, isNull);
    });
  });

  group('with scripted tracking', () {
    late StreamController<Result<RideTracking>> updates;
    late _MockWatchRideTracking watch;

    setUp(() {
      updates = StreamController<Result<RideTracking>>();
      watch = _MockWatchRideTracking();
      when(() => watch(any())).thenAnswer((_) => updates.stream);
    });
    // Not awaited: close() never completes if nothing listened.
    tearDown(() => unawaited(updates.close()));

    Future<RideBloc> activeBloc() async {
      final bloc = _buildBloc(watch: watch);
      bloc.add(RideBookingSubmitted(await bookingDraft()));
      await _until(bloc, (s) => s.phase == RidePhase.active);
      return bloc;
    }

    test('ignores snapshots that would move the ride backwards', () async {
      final bloc = await activeBloc();
      addTearDown(bloc.close);
      final id = bloc.state.ride!.id;

      updates.add(Ok(_snapshot(id, RideStatus.rideStarted)));
      await _until(bloc, (s) => s.ride!.status == RideStatus.rideStarted);
      updates
        ..add(Ok(_snapshot(id, RideStatus.driverArriving)))
        ..add(Ok(_snapshot(id, RideStatus.driverNotFound)));
      await pumpEventQueue();
      expect(bloc.state.ride!.status, RideStatus.rideStarted);
      expect(bloc.state.phase, RidePhase.active);
    });

    test('ignores snapshots for another ride', () async {
      final bloc = await activeBloc();
      addTearDown(bloc.close);

      updates.add(Ok(_snapshot('ride_other', RideStatus.rideCompleted)));
      await pumpEventQueue();
      expect(bloc.state.phase, RidePhase.active);
    });

    test(
      'a failed poll flags the connection; the next one clears it',
      () async {
        final bloc = await activeBloc();
        addTearDown(bloc.close);
        final id = bloc.state.ride!.id;

        updates.add(const Err(NetworkFailure()));
        await _until(bloc, (s) => s.connectionLost);
        updates.add(Ok(_snapshot(id, RideStatus.driverAssigned)));
        final state = await _until(bloc, (s) => !s.connectionLost);
        expect(state.ride!.status, RideStatus.driverAssigned);
      },
    );

    test('payment failure can be retried', () async {
      final bloc = await activeBloc();
      addTearDown(bloc.close);
      final id = bloc.state.ride!.id;

      // Let the server finish the trip, then fail the receipt fetch and the
      // first payment attempt.
      clock.advance(const Duration(minutes: 5));
      sl<MockApiSimulator>().failNext(MockFault.network, count: 2);
      updates.add(Ok(_snapshot(id, RideStatus.rideCompleted)));

      var state = await _until(
        bloc,
        (s) => s.payment == RidePaymentStatus.failed,
      );
      expect(state.phase, RidePhase.completed);
      expect(state.paymentError, isNotNull);

      bloc.add(const RidePaymentRequested());
      state = await _until(bloc, (s) => s.payment == RidePaymentStatus.paid);
      expect(state.paymentResult, isNotNull);
    });

    blocTest<RideBloc, RideState>(
      'cancel, retry and rating are ignored while idle',
      build: () => _buildBloc(watch: watch),
      act: (bloc) => bloc
        ..add(const RideCancelRequested('Changed my plans'))
        ..add(const RideRetryRequested())
        ..add(const RideRatingSubmitted(rating: 4))
        ..add(const RidePaymentRequested()),
      expect: () => const <RideState>[],
    );
  });
}
