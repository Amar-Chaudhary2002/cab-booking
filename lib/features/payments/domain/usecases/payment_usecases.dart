import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/payment_method.dart';
import '../repositories/payment_repository.dart';

class GetPaymentMethods implements UseCase<List<PaymentMethod>, NoParams> {
  const GetPaymentMethods(this._repository);

  final PaymentRepository _repository;

  @override
  Future<List<PaymentMethod>> call([NoParams _ = const NoParams()]) =>
      _repository.getPaymentMethods();
}

class AddUpiMethod implements UseCase<PaymentMethod, String> {
  const AddUpiMethod(this._repository);

  static final RegExp upiPattern = RegExp(
    r'^[a-zA-Z0-9._-]{2,256}@[a-zA-Z]{2,64}$',
  );

  final PaymentRepository _repository;

  static String? validate(String? value) {
    final upi = value?.trim() ?? '';
    if (upi.isEmpty) return 'Enter your UPI ID';
    if (!upiPattern.hasMatch(upi)) {
      return 'Enter a valid UPI ID, like name@bank';
    }
    return null;
  }

  @override
  Future<PaymentMethod> call(String upiId) async {
    final error = validate(upiId);
    if (error != null) {
      throw ValidationFailure(error, fieldErrors: {'upi_id': error});
    }
    return _repository.addUpi(upiId.trim().toLowerCase());
  }
}

class AddCardParams extends Equatable {
  const AddCardParams({
    required this.brand,
    required this.last4,
    this.holderName,
  });

  final CardBrand? brand;
  final String last4;
  final String? holderName;

  @override
  List<Object?> get props => [brand, last4, holderName];
}

/// Saves a *demo* card reference: brand and last four digits only. Real card
/// numbers must only ever be entered into a payment gateway's own SDK.
class AddCardMethod implements UseCase<PaymentMethod, AddCardParams> {
  const AddCardMethod(this._repository);

  final PaymentRepository _repository;

  static String? validateLast4(String? value) {
    final digits = value?.trim() ?? '';
    if (digits.isEmpty) return 'Enter the last 4 digits';
    if (!RegExp(r'^\d{4}$').hasMatch(digits)) return 'Enter exactly 4 digits';
    return null;
  }

  @override
  Future<PaymentMethod> call(AddCardParams params) async {
    final errors = <String, String>{
      if (params.brand == null) 'card_brand': 'Choose the card network',
      'card_last4': ?validateLast4(params.last4),
    };
    if (errors.isNotEmpty) {
      throw ValidationFailure(errors.values.first, fieldErrors: errors);
    }
    final name = params.holderName?.trim();
    return _repository.addCard(
      brand: params.brand!,
      last4: params.last4.trim(),
      holderName: name == null || name.isEmpty ? null : name,
    );
  }
}

class PayForRideParams extends Equatable {
  const PayForRideParams({
    required this.rideId,
    required this.paymentMethodId,
    required this.amount,
  });

  final String rideId;
  final String paymentMethodId;
  final double amount;

  @override
  List<Object?> get props => [rideId, paymentMethodId, amount];
}

class PayForRide implements UseCase<PaymentResult, PayForRideParams> {
  const PayForRide(this._repository);

  final PaymentRepository _repository;

  @override
  Future<PaymentResult> call(PayForRideParams params) async {
    if (params.amount <= 0) {
      throw const BusinessFailure('Nothing to pay for this ride.');
    }
    final payment = await _repository.payForRide(
      rideId: params.rideId,
      paymentMethodId: params.paymentMethodId,
      amount: params.amount,
    );
    if (!payment.isSuccessful) {
      throw BusinessFailure(payment.message ?? 'The payment was declined.');
    }
    return payment;
  }
}
