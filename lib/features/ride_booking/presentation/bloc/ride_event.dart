part of 'ride_bloc.dart';

sealed class RideEvent extends Equatable {
  const RideEvent();

  @override
  List<Object?> get props => const [];
}

/// "Confirm booking" on the confirmation screen.
final class RideBookingSubmitted extends RideEvent {
  const RideBookingSubmitted(this.draft);

  final BookingDraft draft;

  @override
  List<Object?> get props => [draft];
}

/// Checks the server for a ride already in progress.
final class RideResumeRequested extends RideEvent {
  const RideResumeRequested();
}

final class _RideTrackingReceived extends RideEvent {
  const _RideTrackingReceived(this.result);

  final RideTracking result;

  @override
  List<Object?> get props => [result];
}

final class RideCancelRequested extends RideEvent {
  const RideCancelRequested(this.reason);

  final String reason;

  @override
  List<Object?> get props => [reason];
}

/// Search again after no driver was found.
final class RideRetryRequested extends RideEvent {
  const RideRetryRequested();
}

/// Pay for the completed ride, optionally with a different method.
final class RidePaymentRequested extends RideEvent {
  const RidePaymentRequested({this.method});

  final PaymentMethod? method;

  @override
  List<Object?> get props => [method];
}

final class RideRatingSubmitted extends RideEvent {
  const RideRatingSubmitted({required this.rating, this.comment});

  final int rating;
  final String? comment;

  @override
  List<Object?> get props => [rating, comment];
}

/// Close a finished ride and return to idle.
final class RideDismissed extends RideEvent {
  const RideDismissed();
}

final class RideSessionReset extends RideEvent {
  const RideSessionReset();
}
