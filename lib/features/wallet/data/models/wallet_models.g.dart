// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WalletBalanceModel _$WalletBalanceModelFromJson(Map<String, dynamic> json) =>
    WalletBalanceModel(
      balance: (json['balance'] as num).toDouble(),
      currency: json['currency'] as String,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$WalletBalanceModelToJson(WalletBalanceModel instance) =>
    <String, dynamic>{
      'balance': instance.balance,
      'currency': instance.currency,
      'updated_at': instance.updatedAt.toIso8601String(),
    };

WalletTransactionModel _$WalletTransactionModelFromJson(
  Map<String, dynamic> json,
) => WalletTransactionModel(
  id: json['id'] as String,
  type: const TransactionTypeConverter().fromJson(json['type'] as String),
  amount: (json['amount'] as num).toDouble(),
  description: json['description'] as String,
  balanceAfter: (json['balance_after'] as num).toDouble(),
  createdAt: DateTime.parse(json['created_at'] as String),
  referenceId: json['reference_id'] as String?,
);

Map<String, dynamic> _$WalletTransactionModelToJson(
  WalletTransactionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'type': const TransactionTypeConverter().toJson(instance.type),
  'amount': instance.amount,
  'description': instance.description,
  'balance_after': instance.balanceAfter,
  'reference_id': ?instance.referenceId,
  'created_at': instance.createdAt.toIso8601String(),
};

AddMoneyRequest _$AddMoneyRequestFromJson(Map<String, dynamic> json) =>
    AddMoneyRequest(
      amount: (json['amount'] as num).toDouble(),
      paymentMethodId: json['payment_method_id'] as String,
    );

Map<String, dynamic> _$AddMoneyRequestToJson(AddMoneyRequest instance) =>
    <String, dynamic>{
      'amount': instance.amount,
      'payment_method_id': instance.paymentMethodId,
    };

AddMoneyResponse _$AddMoneyResponseFromJson(Map<String, dynamic> json) =>
    AddMoneyResponse(
      transaction: WalletTransactionModel.fromJson(
        json['transaction'] as Map<String, dynamic>,
      ),
      wallet: WalletBalanceModel.fromJson(
        json['wallet'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$AddMoneyResponseToJson(AddMoneyResponse instance) =>
    <String, dynamic>{
      'transaction': instance.transaction.toJson(),
      'wallet': instance.wallet.toJson(),
    };
