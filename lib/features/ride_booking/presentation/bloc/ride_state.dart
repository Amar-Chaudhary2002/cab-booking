part of 'ride_bloc.dart';

enum RidePhase {
  /// No ride: the home screen.
  idle,

  /// Booking request in flight.
  booking,

  /// Searching for a driver, driver on the way, or trip in progress.
  active,
  completed,
  cancelled,
  noDriver,
}

enum RidePaymentStatus { pending, processing, paid, failed }

enum RideRatingStatus { idle, submitting, submitted }

class RideState extends Equatable {
  const RideState({
    this.phase = RidePhase.idle,
    this.draft,
    this.ride,
    this.tracking,
    this.bookingFailure,
    this.isCancelling = false,
    this.connectionLost = false,
    this.payment = RidePaymentStatus.pending,
    this.paymentResult,
    this.paymentError,
    this.rating = RideRatingStatus.idle,
    this.actionError,
    this.actionErrorId = 0,
  });

  final RidePhase phase;

  /// What was booked; kept so "no driver found" can retry.
  final BookingDraft? draft;
  final Ride? ride;
  final RideTracking? tracking;

  /// Why the last booking attempt failed (shown on the confirmation screen).
  final Failure? bookingFailure;
  final bool isCancelling;

  /// The latest tracking poll failed; the last known state is still shown.
  final bool connectionLost;
  final RidePaymentStatus payment;
  final PaymentResult? paymentResult;
  final String? paymentError;
  final RideRatingStatus rating;

  /// One-off error for a snackbar. [actionErrorId] changes with every error
  /// so repeating the same message still notifies listeners.
  final String? actionError;
  final int actionErrorId;

  bool get isBusy => phase == RidePhase.booking;
  bool get hasActiveRide => phase == RidePhase.active;
  bool get isFinished =>
      phase == RidePhase.completed ||
      phase == RidePhase.cancelled ||
      phase == RidePhase.noDriver;

  RideState copyWith({
    RidePhase? phase,
    Ride? ride,
    RideTracking? tracking,
    bool? isCancelling,
    bool? connectionLost,
    RidePaymentStatus? payment,
    PaymentResult? paymentResult,
    String? paymentError,
    RideRatingStatus? rating,
    String? actionError,
  }) {
    return RideState(
      phase: phase ?? this.phase,
      draft: draft,
      ride: ride ?? this.ride,
      tracking: tracking ?? this.tracking,
      bookingFailure: bookingFailure,
      isCancelling: isCancelling ?? this.isCancelling,
      connectionLost: connectionLost ?? this.connectionLost,
      payment: payment ?? this.payment,
      paymentResult: paymentResult ?? this.paymentResult,
      paymentError: payment == RidePaymentStatus.failed
          ? paymentError ?? this.paymentError
          : null,
      rating: rating ?? this.rating,
      actionError: actionError,
      actionErrorId: actionError == null ? actionErrorId : actionErrorId + 1,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    draft,
    ride,
    tracking,
    bookingFailure,
    isCancelling,
    connectionLost,
    payment,
    paymentResult,
    paymentError,
    rating,
    actionError,
    actionErrorId,
  ];
}
