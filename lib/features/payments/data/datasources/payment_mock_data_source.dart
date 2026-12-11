import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_commerce_server.dart';
import '../../../../core/mock/mock_ride_server.dart';
import '../../../../core/mock/mock_session.dart';
import '../models/payment_models.dart';
import 'payment_data_source.dart';

class PaymentMockDataSource implements PaymentDataSource {
  const PaymentMockDataSource({
    required this._simulator,
    required this._session,
    required this._commerce,
    required this._rides,
  });

  final MockApiSimulator _simulator;
  final MockSession _session;
  final MockCommerceServer _commerce;
  final MockRideServer _rides;

  @override
  Future<List<PaymentMethodModel>> getPaymentMethods() => _simulator(
    () async => _commerce
        .methods(await _session.requireUserId())
        .map(PaymentMethodModel.fromJson)
        .toList(),
  );

  @override
  Future<PaymentMethodModel> addPaymentMethod(
    AddPaymentMethodRequest request,
  ) => _simulator(
    () async => PaymentMethodModel.fromJson(
      _commerce.addMethod(await _session.requireUserId(), request.toJson()),
    ),
  );

  /// Simulated processor: takes a moment, like a real authorisation.
  @override
  Future<PaymentResultModel> processPayment(ProcessPaymentRequest request) =>
      _simulator(
        () async => PaymentResultModel.fromJson(
          _rides.processPayment(
            userId: await _session.requireUserId(),
            rideId: request.rideId,
            paymentMethodId: request.paymentMethodId,
            amount: request.amount,
          ),
        ),
        latency: const Duration(milliseconds: 1500),
      );
}
