import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/enums/app_enums.dart';
import '../entities/wallet.dart';
import '../repositories/wallet_repository.dart';

class GetWalletBalance implements UseCase<WalletBalance, NoParams> {
  const GetWalletBalance(this._repository);

  final WalletRepository _repository;

  @override
  Future<WalletBalance> call([NoParams _ = const NoParams()]) =>
      _repository.getBalance();
}

class WalletTransactionsParams extends Equatable {
  const WalletTransactionsParams({this.type, this.page = 1});

  final TransactionType? type;
  final int page;

  @override
  List<Object?> get props => [type, page];
}

class GetWalletTransactions
    implements UseCase<WalletTransactionPage, WalletTransactionsParams> {
  const GetWalletTransactions(this._repository);

  final WalletRepository _repository;

  @override
  Future<WalletTransactionPage> call(WalletTransactionsParams params) =>
      _repository.getTransactions(type: params.type, page: params.page);
}

class AddMoneyParams extends Equatable {
  const AddMoneyParams({required this.amount, required this.paymentMethodId});

  final double? amount;
  final String? paymentMethodId;

  @override
  List<Object?> get props => [amount, paymentMethodId];
}

class AddMoneyToWallet implements UseCase<TopUpResult, AddMoneyParams> {
  const AddMoneyToWallet(this._repository);

  static const double minAmount = 10;
  static const double maxAmount = 10000;

  final WalletRepository _repository;

  static String? validateAmount(double? amount) {
    if (amount == null) return 'Enter an amount';
    if (amount < minAmount) return 'Add at least ₹10';
    if (amount > maxAmount) return 'You can add up to ₹10,000 at a time';
    if (amount != amount.roundToDouble()) return 'Use whole rupees';
    return null;
  }

  @override
  Future<TopUpResult> call(AddMoneyParams params) async {
    final errors = <String, String>{
      'amount': ?validateAmount(params.amount),
      if (params.paymentMethodId == null)
        'payment_method_id': 'Choose how to pay',
    };
    if (errors.isNotEmpty) {
      throw ValidationFailure(errors.values.first, fieldErrors: errors);
    }
    return _repository.addMoney(
      amount: params.amount!,
      paymentMethodId: params.paymentMethodId!,
    );
  }
}
