import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_commerce_server.dart';
import '../../../../core/mock/mock_session.dart';
import '../../../../core/network/paged_response.dart';
import '../models/wallet_models.dart';
import 'wallet_data_source.dart';

class WalletMockDataSource implements WalletDataSource {
  const WalletMockDataSource({
    required this._simulator,
    required this._session,
    required this._commerce,
  });

  final MockApiSimulator _simulator;
  final MockSession _session;
  final MockCommerceServer _commerce;

  @override
  Future<WalletBalanceModel> getBalance() => _simulator(
    () async => WalletBalanceModel.fromJson(
      _commerce.balance(await _session.requireUserId()),
    ),
  );

  @override
  Future<PagedResponse<WalletTransactionModel>> getTransactions({
    required int page,
    required int limit,
    String? type,
  }) => _simulator(() async {
    final rows = _commerce.transactions(
      await _session.requireUserId(),
      type: type,
    );
    return PagedResponse(
      items: rows
          .skip((page - 1) * limit)
          .take(limit)
          .map(WalletTransactionModel.fromJson)
          .toList(),
      page: page,
      limit: limit,
      total: rows.length,
    );
  });

  /// Simulates a successful top-up; no gateway is contacted.
  @override
  Future<AddMoneyResponse> addMoney(AddMoneyRequest request) => _simulator(
    () async => AddMoneyResponse.fromJson(
      _commerce.addMoney(
        await _session.requireUserId(),
        amount: request.amount,
        paymentMethodId: request.paymentMethodId,
      ),
    ),
    latency: const Duration(milliseconds: 1200),
  );
}
