import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/payment_data_source.dart';
import '../models/payment_models.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  const PaymentRepositoryImpl(this._remote);

  final PaymentDataSource _remote;

  @override
  Future<List<PaymentMethod>> getPaymentMethods() => guardApiCall(
    () async => (await _remote.getPaymentMethods()).map(toEntity).toList(),
  );

  @override
  Future<PaymentMethod> addUpi(String upiId) => guardApiCall(
    () async => toEntity(
      await _remote.addPaymentMethod(
        AddPaymentMethodRequest(type: PaymentMethodType.upi, upiId: upiId),
      ),
    ),
  );

  @override
  Future<PaymentMethod> addCard({
    required CardBrand brand,
    required String last4,
    String? holderName,
  }) => guardApiCall(
    () async => toEntity(
      await _remote.addPaymentMethod(
        AddPaymentMethodRequest(
          type: PaymentMethodType.card,
          cardBrand: brand.displayName,
          cardLast4: last4,
          cardHolderName: holderName,
        ),
      ),
    ),
  );

  @override
  Future<PaymentResult> payForRide({
    required String rideId,
    required String paymentMethodId,
    required double amount,
  }) => guardApiCall(() async {
    final result = await _remote.processPayment(
      ProcessPaymentRequest(
        rideId: rideId,
        paymentMethodId: paymentMethodId,
        amount: amount,
      ),
    );
    return PaymentResult(
      transactionId: result.transactionId,
      status: result.status,
      amount: result.amount,
      method: result.paymentMethod,
      processedAt: result.processedAt,
      message: result.message,
    );
  });

  static PaymentMethod toEntity(PaymentMethodModel model) => PaymentMethod(
    id: model.id,
    type: model.type,
    label: model.label,
    detail: model.detail,
    isDefault: model.isDefault,
  );
}
