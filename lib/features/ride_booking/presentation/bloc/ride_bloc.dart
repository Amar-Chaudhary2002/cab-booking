import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_status.dart';
import '../../../driver_tracking/domain/entities/ride_tracking.dart';
import '../../../driver_tracking/domain/usecases/tracking_usecases.dart';
import '../../../payments/domain/entities/payment_method.dart';
import '../../../payments/domain/usecases/payment_usecases.dart';
import '../../domain/entities/fare_estimate.dart';
import '../../domain/entities/ride_lifecycle.dart';
import '../../domain/usecases/ride_usecases.dart';

part 'ride_event.dart';
part 'ride_state.dart';

/// Owns the passenger's current ride, from booking to payment and rating.
///
/// Status changes arrive from [WatchRideTracking] and are applied only when
/// [RideLifecycle] allows them, so a stale or out-of-order snapshot can never
/// move a ride backwards.
class RideBloc extends Bloc<RideEvent, RideState> {
  RideBloc({
    required this._bookRide,
    required this._estimateFare,
    required this._getRide,
    required this._getActiveRide,
    required this._cancelRide,
    required this._rateRide,
    required this._payForRide,
    required this._watchTracking,
  }) : super(const RideState()) {
    on<RideBookingSubmitted>(_onBookingSubmitted);
    on<RideResumeRequested>(_onResumeRequested);
    on<_RideTrackingReceived>(_onTrackingReceived);
    on<RideCancelRequested>(_onCancelRequested);
    on<RideRetryRequested>(_onRetryRequested);
    on<RidePaymentRequested>(_onPaymentRequested);
    on<RideRatingSubmitted>(_onRatingSubmitted);
    on<RideDismissed>(_onDismissed);
    on<RideSessionReset>(_onSessionReset);
  }

  final BookRide _bookRide;
  final EstimateFare _estimateFare;
  final GetRide _getRide;
  final GetActiveRide _getActiveRide;
  final CancelRide _cancelRide;
  final RateRide _rateRide;
  final PayForRide _payForRide;
  final WatchRideTracking _watchTracking;

  StreamSubscription<RideTracking>? _tracking;

  // ---------------------------------------------------------------------------
  // Booking

  Future<void> _onBookingSubmitted(
    RideBookingSubmitted event,
    Emitter<RideState> emit,
  ) async {
    if (state.isBusy || state.hasActiveRide) return;
    emit(RideState(phase: RidePhase.booking, draft: event.draft));
    await _book(event.draft, emit);
  }

  Future<void> _book(BookingDraft draft, Emitter<RideState> emit) async {
    final result = await _bookRide(draft);
    switch (result) {
      case Err(:final failure):
        // Back to the confirmation screen with the reason.
        emit(RideState(draft: draft, bookingFailure: failure));
      case Ok(value: final ride):
        emit(RideState(phase: RidePhase.active, draft: draft, ride: ride));
        _startTracking(ride.id);
    }
  }

  /// After "no driver found": price the same trip again and re-book the same
  /// ride type, so a stale estimate can't block the retry.
  Future<void> _onRetryRequested(
    RideRetryRequested event,
    Emitter<RideState> emit,
  ) async {
    final draft = state.draft;
    if (draft == null || state.phase != RidePhase.noDriver) return;
    emit(RideState(phase: RidePhase.booking, draft: draft));

    final estimate = await _estimateFare(
      EstimateFareParams(pickup: draft.pickup, destination: draft.destination),
    );
    switch (estimate) {
      case Err(:final failure):
        emit(
          RideState(
            phase: RidePhase.noDriver,
            draft: draft,
            ride: state.ride,
            actionError: failure.message,
            actionErrorId: state.actionErrorId + 1,
          ),
        );
      case Ok(value: final fresh):
        final option = fresh.option(draft.option.category);
        if (option == null || !option.available) {
          emit(
            RideState(
              phase: RidePhase.noDriver,
              draft: draft,
              actionError:
                  '${draft.option.category.displayName} is not available '
                  'right now. Choose another ride.',
              actionErrorId: state.actionErrorId + 1,
            ),
          );
          return;
        }
        await _book(
          BookingDraft(
            pickup: draft.pickup,
            destination: draft.destination,
            estimate: fresh,
            option: option,
            paymentMethod: draft.paymentMethod,
          ),
          emit,
        );
    }
  }

  /// Restores a ride that is still in progress (e.g. after an app restart).
  Future<void> _onResumeRequested(
    RideResumeRequested event,
    Emitter<RideState> emit,
  ) async {
    if (state.phase != RidePhase.idle || state.isBusy) return;
    final result = await _getActiveRide();
    if (state.phase != RidePhase.idle) return; // a booking started meanwhile
    switch (result) {
      case Ok(value: final Ride ride):
        emit(RideState(phase: RidePhase.active, ride: ride));
        _startTracking(ride.id);
      case Ok():
      case Err():
        // Nothing to resume, or offline: the home screen works without it.
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // Tracking

  void _startTracking(String rideId) {
    unawaited(_tracking?.cancel());
    _tracking = _watchTracking(rideId)
        .listen((result) => add(_RideTrackingReceived(result)));
  }

  Future<void> _stopTracking() async {
    await _tracking?.cancel();
    _tracking = null;
  }

  Future<void> _onTrackingReceived(
    _RideTrackingReceived event,
    Emitter<RideState> emit,
  ) async {
    final ride = state.ride;
    if (ride == null) return;

    final snapshot = event.result.valueOrNull;
    if (snapshot == null) {
      emit(state.copyWith(connectionLost: true));
      return;
    }
    if (snapshot.rideId != ride.id) return;
    if (!RideLifecycle.canTransition(ride.status, snapshot.status)) return;

    final updated = ride.copyWith(
      status: snapshot.status,
      driver: snapshot.driver,
    );
    emit(
      state.copyWith(
        phase: _phaseFor(snapshot.status),
        ride: updated,
        tracking: snapshot,
        connectionLost: false,
      ),
    );

    if (snapshot.status.isTerminal) {
      await _stopTracking();
      if (snapshot.status == RideStatus.rideCompleted) {
        await _onCompleted(updated, emit);
      }
    }
  }

  static RidePhase _phaseFor(RideStatus status) => switch (status) {
    RideStatus.rideCompleted => RidePhase.completed,
    RideStatus.rideCancelled => RidePhase.cancelled,
    RideStatus.driverNotFound => RidePhase.noDriver,
    _ => RidePhase.active,
  };

  /// Loads the final ride record, then charges the chosen method.
  Future<void> _onCompleted(Ride ride, Emitter<RideState> emit) async {
    final fresh = await _getRide(ride.id);
    if (fresh case Ok(:final value)) emit(state.copyWith(ride: value));
    await _pay(emit);
  }

  // ---------------------------------------------------------------------------
  // Payment

  Future<void> _onPaymentRequested(
    RidePaymentRequested event,
    Emitter<RideState> emit,
  ) async {
    if (state.phase != RidePhase.completed ||
        state.payment == RidePaymentStatus.processing ||
        state.payment == RidePaymentStatus.paid) {
      return;
    }
    await _pay(emit, method: event.method);
  }

  Future<void> _pay(Emitter<RideState> emit, {PaymentMethod? method}) async {
    final ride = state.ride!;
    final methodId = method?.id ?? ride.paymentMethodId;
    if (methodId == null) {
      emit(
        state.copyWith(
          payment: RidePaymentStatus.failed,
          paymentError: 'Choose how you would like to pay.',
        ),
      );
      return;
    }
    emit(state.copyWith(payment: RidePaymentStatus.processing));
    final result = await _payForRide(
      PayForRideParams(
        rideId: ride.id,
        paymentMethodId: methodId,
        amount: ride.fare.total,
      ),
    );
    switch (result) {
      case Ok(:final value):
        emit(
          state.copyWith(
            payment: RidePaymentStatus.paid,
            paymentResult: value,
            ride: ride.copyWith(
              paymentMethod: value.method,
              paymentMethodId: methodId,
            ),
          ),
        );
      case Err(failure: BusinessFailure(code: 'ALREADY_PAID')):
        emit(state.copyWith(payment: RidePaymentStatus.paid));
      case Err(:final failure):
        emit(
          state.copyWith(
            payment: RidePaymentStatus.failed,
            paymentError: failure.message,
          ),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Cancel, rate, dismiss

  Future<void> _onCancelRequested(
    RideCancelRequested event,
    Emitter<RideState> emit,
  ) async {
    final ride = state.ride;
    if (ride == null || state.isCancelling || state.phase != RidePhase.active) {
      return;
    }
    emit(state.copyWith(isCancelling: true));
    final result = await _cancelRide(
      CancelRideParams(ride: ride, reason: event.reason),
    );
    switch (result) {
      case Ok(value: final cancelled):
        await _stopTracking();
        emit(
          state.copyWith(
            phase: RidePhase.cancelled,
            ride: cancelled,
            isCancelling: false,
          ),
        );
      case Err(:final failure):
        emit(state.copyWith(isCancelling: false, actionError: failure.message));
    }
  }

  Future<void> _onRatingSubmitted(
    RideRatingSubmitted event,
    Emitter<RideState> emit,
  ) async {
    final ride = state.ride;
    if (ride == null ||
        state.phase != RidePhase.completed ||
        state.rating == RideRatingStatus.submitting) {
      return;
    }
    emit(state.copyWith(rating: RideRatingStatus.submitting));
    final result = await _rateRide(
      RateRideParams(
        rideId: ride.id,
        rating: event.rating,
        comment: event.comment,
      ),
    );
    switch (result) {
      case Ok(value: final rated):
        emit(state.copyWith(rating: RideRatingStatus.submitted, ride: rated));
      case Err(:final failure):
        emit(
          state.copyWith(
            rating: RideRatingStatus.idle,
            actionError: failure.message,
          ),
        );
    }
  }

  /// Leaves a finished ride (or a failed booking) and returns to idle.
  Future<void> _onDismissed(
    RideDismissed event,
    Emitter<RideState> emit,
  ) async {
    if (state.hasActiveRide || state.isBusy) return;
    await _stopTracking();
    emit(const RideState());
  }

  /// A different user signed in, or the user signed out.
  Future<void> _onSessionReset(
    RideSessionReset event,
    Emitter<RideState> emit,
  ) async {
    await _stopTracking();
    emit(const RideState());
  }

  @override
  Future<void> close() async {
    await _stopTracking();
    return super.close();
  }
}
