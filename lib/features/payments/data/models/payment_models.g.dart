// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PaymentMethodModel _$PaymentMethodModelFromJson(Map<String, dynamic> json) =>
    PaymentMethodModel(
      id: json['id'] as String,
      type: const PaymentMethodTypeConverter().fromJson(json['type'] as String),
      label: json['label'] as String,
      isDefault: json['is_default'] as bool,
      detail: json['detail'] as String?,
    );

Map<String, dynamic> _$PaymentMethodModelToJson(PaymentMethodModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': const PaymentMethodTypeConverter().toJson(instance.type),
      'label': instance.label,
      'detail': ?instance.detail,
      'is_default': instance.isDefault,
    };

AddPaymentMethodRequest _$AddPaymentMethodRequestFromJson(
  Map<String, dynamic> json,
) => AddPaymentMethodRequest(
  type: const PaymentMethodTypeConverter().fromJson(json['type'] as String),
  upiId: json['upi_id'] as String?,
  cardBrand: json['card_brand'] as String?,
  cardLast4: json['card_last4'] as String?,
  cardHolderName: json['card_holder_name'] as String?,
);

Map<String, dynamic> _$AddPaymentMethodRequestToJson(
  AddPaymentMethodRequest instance,
) => <String, dynamic>{
  'type': const PaymentMethodTypeConverter().toJson(instance.type),
  'upi_id': ?instance.upiId,
  'card_brand': ?instance.cardBrand,
  'card_last4': ?instance.cardLast4,
  'card_holder_name': ?instance.cardHolderName,
};

ProcessPaymentRequest _$ProcessPaymentRequestFromJson(
  Map<String, dynamic> json,
) => ProcessPaymentRequest(
  rideId: json['ride_id'] as String,
  paymentMethodId: json['payment_method_id'] as String,
  amount: (json['amount'] as num).toDouble(),
);

Map<String, dynamic> _$ProcessPaymentRequestToJson(
  ProcessPaymentRequest instance,
) => <String, dynamic>{
  'ride_id': instance.rideId,
  'payment_method_id': instance.paymentMethodId,
  'amount': instance.amount,
};

PaymentResultModel _$PaymentResultModelFromJson(Map<String, dynamic> json) =>
    PaymentResultModel(
      transactionId: json['transaction_id'] as String,
      status: const PaymentStatusConverter().fromJson(json['status'] as String),
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: const PaymentMethodTypeConverter().fromJson(
        json['payment_method'] as String,
      ),
      processedAt: DateTime.parse(json['processed_at'] as String),
      message: json['message'] as String?,
    );

Map<String, dynamic> _$PaymentResultModelToJson(PaymentResultModel instance) =>
    <String, dynamic>{
      'transaction_id': instance.transactionId,
      'status': const PaymentStatusConverter().toJson(instance.status),
      'amount': instance.amount,
      'payment_method': const PaymentMethodTypeConverter().toJson(
        instance.paymentMethod,
      ),
      'message': ?instance.message,
      'processed_at': instance.processedAt.toIso8601String(),
    };

PaymentTransactionModel _$PaymentTransactionModelFromJson(
  Map<String, dynamic> json,
) => PaymentTransactionModel(
  id: json['id'] as String,
  amount: (json['amount'] as num).toDouble(),
  status: const PaymentStatusConverter().fromJson(json['status'] as String),
  paymentMethod: const PaymentMethodTypeConverter().fromJson(
    json['payment_method'] as String,
  ),
  description: json['description'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  rideId: json['ride_id'] as String?,
);

Map<String, dynamic> _$PaymentTransactionModelToJson(
  PaymentTransactionModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'ride_id': ?instance.rideId,
  'amount': instance.amount,
  'status': const PaymentStatusConverter().toJson(instance.status),
  'payment_method': const PaymentMethodTypeConverter().toJson(
    instance.paymentMethod,
  ),
  'description': instance.description,
  'created_at': instance.createdAt.toIso8601String(),
};
