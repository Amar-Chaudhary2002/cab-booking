import '../models/payment_models.dart';

abstract interface class PaymentDataSource {
  Future<List<PaymentMethodModel>> getPaymentMethods();
  Future<PaymentMethodModel> addPaymentMethod(AddPaymentMethodRequest request);
  Future<PaymentResultModel> processPayment(ProcessPaymentRequest request);
}
