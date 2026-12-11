import '../entities/payment_method.dart';

abstract interface class PaymentRepository {
  Future<List<PaymentMethod>> getPaymentMethods();

  Future<PaymentMethod> addUpi(String upiId);

  /// Only the brand and last four digits are ever sent or stored.
  Future<PaymentMethod> addCard({
    required CardBrand brand,
    required String last4,
    String? holderName,
  });

  Future<PaymentResult> payForRide({
    required String rideId,
    required String paymentMethodId,
    required double amount,
  });
}
