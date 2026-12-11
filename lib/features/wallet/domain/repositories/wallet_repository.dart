import '../../../../shared/enums/app_enums.dart';
import '../entities/wallet.dart';

abstract interface class WalletRepository {
  Future<WalletBalance> getBalance();

  /// [type] null returns credits and debits.
  Future<WalletTransactionPage> getTransactions({
    TransactionType? type,
    int page = 1,
  });

  Future<TopUpResult> addMoney({
    required double amount,
    required String paymentMethodId,
  });
}
