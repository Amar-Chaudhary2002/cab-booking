import '../../../../core/error/exception_mapper.dart';
import '../../../../core/network/paged_response.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_data_source.dart';
import '../models/wallet_models.dart';

class WalletRepositoryImpl implements WalletRepository {
  const WalletRepositoryImpl(this._remote);

  final WalletDataSource _remote;

  @override
  Future<WalletBalance> getBalance() =>
      guardApiCall(() async => _balance(await _remote.getBalance()));

  @override
  Future<WalletTransactionPage> getTransactions({
    TransactionType? type,
    int page = 1,
  }) => guardApiCall(() async {
    final response = await _remote.getTransactions(
      page: page,
      limit: PagedResponse.defaultPageSize,
      type: type == null ? null : const TransactionTypeConverter().toJson(type),
    );
    return WalletTransactionPage(
      items: response.items.map(_transaction).toList(),
      page: response.page,
      hasMore: response.hasMore,
    );
  });

  @override
  Future<TopUpResult> addMoney({
    required double amount,
    required String paymentMethodId,
  }) => guardApiCall(() async {
    final response = await _remote.addMoney(
      AddMoneyRequest(amount: amount, paymentMethodId: paymentMethodId),
    );
    return TopUpResult(
      transaction: _transaction(response.transaction),
      balance: _balance(response.wallet),
    );
  });

  static WalletBalance _balance(WalletBalanceModel model) => WalletBalance(
    amount: model.balance,
    currency: model.currency,
    updatedAt: model.updatedAt,
  );

  static WalletTransaction _transaction(WalletTransactionModel model) =>
      WalletTransaction(
        id: model.id,
        type: model.type,
        amount: model.amount,
        description: model.description,
        balanceAfter: model.balanceAfter,
        createdAt: model.createdAt,
        referenceId: model.referenceId,
      );
}
