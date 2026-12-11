import '../../../../core/network/paged_response.dart';
import '../models/wallet_models.dart';

abstract interface class WalletDataSource {
  Future<WalletBalanceModel> getBalance();
  Future<PagedResponse<WalletTransactionModel>> getTransactions({
    required int page,
    required int limit,
    String? type,
  });
  Future<AddMoneyResponse> addMoney(AddMoneyRequest request);
}
