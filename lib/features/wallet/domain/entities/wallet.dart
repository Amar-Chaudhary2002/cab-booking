import 'package:equatable/equatable.dart';

import '../../../../shared/enums/app_enums.dart';

class WalletBalance extends Equatable {
  const WalletBalance({
    required this.amount,
    required this.currency,
    required this.updatedAt,
  });

  final double amount;
  final String currency;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [amount, currency, updatedAt];
}

class WalletTransaction extends Equatable {
  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.balanceAfter,
    required this.createdAt,
    this.referenceId,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final String description;
  final double balanceAfter;
  final DateTime createdAt;

  /// Ride or payment this transaction relates to.
  final String? referenceId;

  bool get isCredit => type == TransactionType.credit;

  @override
  List<Object?> get props => [
    id,
    type,
    amount,
    description,
    balanceAfter,
    createdAt,
    referenceId,
  ];
}

class WalletTransactionPage extends Equatable {
  const WalletTransactionPage({
    required this.items,
    required this.page,
    required this.hasMore,
  });

  final List<WalletTransaction> items;
  final int page;
  final bool hasMore;

  @override
  List<Object?> get props => [items, page, hasMore];
}

class TopUpResult extends Equatable {
  const TopUpResult({required this.transaction, required this.balance});

  final WalletTransaction transaction;
  final WalletBalance balance;

  @override
  List<Object?> get props => [transaction, balance];
}
