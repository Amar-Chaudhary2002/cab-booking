import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../wallet/domain/repositories/wallet_repository.dart';
import '../entities/fare_estimate.dart';
import '../entities/ride_page.dart';
import '../repositories/ride_repository.dart';
import '../services/fare_calculator.dart';

class EstimateFareParams extends Equatable {
  const EstimateFareParams({required this.pickup, required this.destination});

  final Place pickup;
  final Place destination;

  @override
  List<Object?> get props => [pickup, destination];
}

/// Route metrics from the server, prices from [FareCalculator].
class EstimateFare implements UseCase<FareEstimate, EstimateFareParams> {
  const EstimateFare(this._repository, {FareCalculator? calculator})
    : _calculator = calculator ?? const FareCalculator();

  final RideRepository _repository;
  final FareCalculator _calculator;

  @override
  Future<FareEstimate> call(EstimateFareParams params) async {
    if (params.pickup.id == params.destination.id) {
      throw const ValidationFailure(
        "Pickup and destination can't be the same place.",
      );
    }
    final route = await _repository.estimateRoute(
      pickup: params.pickup.location,
      destination: params.destination.location,
    );
    return FareEstimate(
      route: route,
      options: [
        for (final a in route.availability)
          RideOption(
            category: a.category,
            etaMinutes: a.etaMinutes,
            available: a.available,
            fare: _calculator.calculate(
              category: a.category,
              distanceKm: route.distanceKm,
              durationMinutes: route.durationMinutes,
              surgeMultiplier: route.surgeMultiplier,
            ),
          ),
      ],
    );
  }
}

/// Validates the draft (availability, freshness, wallet balance) and books.
class BookRide implements UseCase<Ride, BookingDraft> {
  BookRide(this._rides, this._wallet, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final RideRepository _rides;
  final WalletRepository _wallet;
  final DateTime Function() _now;

  @override
  Future<Ride> call(BookingDraft draft) async {
    if (!draft.option.available) {
      throw BusinessFailure(
        '${draft.option.category.displayName} is not available for this '
        'trip. Choose another ride.',
        code: 'CATEGORY_UNAVAILABLE',
      );
    }
    if (draft.estimate.isExpired(_now())) {
      throw const BusinessFailure(
        'Prices have been updated. Please review your fare.',
        code: 'ESTIMATE_EXPIRED',
      );
    }
    if (draft.paymentMethod.type == PaymentMethodType.wallet) {
      final balance = await _wallet.getBalance();
      if (balance.amount < draft.option.fare.total) {
        throw const BusinessFailure(
          'Your wallet balance is too low for this ride. Add money or '
          'choose another payment method.',
          code: 'INSUFFICIENT_BALANCE',
        );
      }
    }
    return _rides.bookRide(draft);
  }
}

class GetRide implements UseCase<Ride, String> {
  const GetRide(this._repository);

  final RideRepository _repository;

  @override
  Future<Ride> call(String rideId) => _repository.getRide(rideId);
}

class GetActiveRide implements UseCase<Ride?, NoParams> {
  const GetActiveRide(this._repository);

  final RideRepository _repository;

  @override
  Future<Ride?> call([NoParams _ = const NoParams()]) =>
      _repository.getActiveRide();
}

class RideHistoryParams extends Equatable {
  const RideHistoryParams(this.filter, {this.page = 1});

  final RideHistoryFilter filter;
  final int page;

  @override
  List<Object?> get props => [filter, page];
}

class GetRideHistory implements UseCase<RidePage, RideHistoryParams> {
  const GetRideHistory(this._repository);

  final RideRepository _repository;

  @override
  Future<RidePage> call(RideHistoryParams params) =>
      _repository.getRideHistory(filter: params.filter, page: params.page);
}

class CancelRideParams extends Equatable {
  const CancelRideParams({required this.ride, required this.reason});

  final Ride ride;
  final String reason;

  @override
  List<Object?> get props => [ride, reason];
}

class CancelRide implements UseCase<Ride, CancelRideParams> {
  const CancelRide(this._repository);

  final RideRepository _repository;

  @override
  Future<Ride> call(CancelRideParams params) async {
    if (!params.ride.status.isCancellable) {
      throw const BusinessFailure(
        'This ride can no longer be cancelled.',
        code: 'NOT_CANCELLABLE',
      );
    }
    final reason = params.reason.trim();
    if (reason.isEmpty) {
      throw const ValidationFailure('Tell us why you are cancelling');
    }
    return _repository.cancelRide(params.ride.id, reason: reason);
  }
}

class RateRideParams extends Equatable {
  const RateRideParams({
    required this.rideId,
    required this.rating,
    this.comment,
  });

  final String rideId;
  final int rating;
  final String? comment;

  @override
  List<Object?> get props => [rideId, rating, comment];
}

class RateRide implements UseCase<Ride, RateRideParams> {
  const RateRide(this._repository);

  static const int maxCommentLength = 250;

  final RideRepository _repository;

  @override
  Future<Ride> call(RateRideParams params) async {
    if (params.rating < 1 || params.rating > 5) {
      throw const ValidationFailure('Choose 1 to 5 stars');
    }
    final comment = params.comment?.trim();
    if (comment != null && comment.length > maxCommentLength) {
      throw const ValidationFailure('Keep your comment under 250 characters');
    }
    return _repository.rateRide(
      params.rideId,
      rating: params.rating,
      comment: comment == null || comment.isEmpty ? null : comment,
    );
  }
}
