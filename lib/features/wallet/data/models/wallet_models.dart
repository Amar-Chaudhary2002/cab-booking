import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';

part 'wallet_models.g.dart';

@JsonSerializable()
class WalletBalanceModel {
  const WalletBalanceModel({
    required this.balance,
    required this.currency,
    required this.updatedAt,
  });

  factory WalletBalanceModel.fromJson(Map<String, dynamic> json) =>
      _$WalletBalanceModelFromJson(json);

  final double balance;

  /// ISO 4217, e.g. `INR`.
  final String currency;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => _$WalletBalanceModelToJson(this);
}

@JsonSerializable()
class WalletTransactionModel {
  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.balanceAfter,
    required this.createdAt,
    this.referenceId,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) =>
      _$WalletTransactionModelFromJson(json);

  final String id;
  @TransactionTypeConverter()
  final TransactionType type;
  final double amount;
  final String description;
  final double balanceAfter;

  /// Ride or payment id this transaction relates to.
  final String? referenceId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => _$WalletTransactionModelToJson(this);
}

/// `POST /wallet/add-money`
@JsonSerializable()
class AddMoneyRequest {
  const AddMoneyRequest({required this.amount, required this.paymentMethodId});

  factory AddMoneyRequest.fromJson(Map<String, dynamic> json) =>
      _$AddMoneyRequestFromJson(json);

  final double amount;
  final String paymentMethodId;

  Map<String, dynamic> toJson() => _$AddMoneyRequestToJson(this);
}

@JsonSerializable()
class AddMoneyResponse {
  const AddMoneyResponse({required this.transaction, required this.wallet});

  factory AddMoneyResponse.fromJson(Map<String, dynamic> json) =>
      _$AddMoneyResponseFromJson(json);

  final WalletTransactionModel transaction;
  final WalletBalanceModel wallet;

  Map<String, dynamic> toJson() => _$AddMoneyResponseToJson(this);
}
