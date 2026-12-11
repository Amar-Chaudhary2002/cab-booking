import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';

part 'payment_models.g.dart';

@JsonSerializable()
class PaymentMethodModel {
  const PaymentMethodModel({
    required this.id,
    required this.type,
    required this.label,
    required this.isDefault,
    this.detail,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentMethodModelFromJson(json);

  final String id;
  @PaymentMethodTypeConverter()
  final PaymentMethodType type;
  final String label;

  /// Masked detail such as `•••• 4242` or `name@okbank`.
  final String? detail;
  final bool isDefault;

  Map<String, dynamic> toJson() => _$PaymentMethodModelToJson(this);
}

/// `POST /payments/methods`
///
/// Only non-sensitive, display-level card data is ever sent (brand and last
/// four digits). Full card numbers must go to a PCI-compliant gateway SDK,
/// never to this API.
@JsonSerializable()
class AddPaymentMethodRequest {
  const AddPaymentMethodRequest({
    required this.type,
    this.upiId,
    this.cardBrand,
    this.cardLast4,
    this.cardHolderName,
  });

  factory AddPaymentMethodRequest.fromJson(Map<String, dynamic> json) =>
      _$AddPaymentMethodRequestFromJson(json);

  @PaymentMethodTypeConverter()
  final PaymentMethodType type;
  final String? upiId;
  final String? cardBrand;
  final String? cardLast4;
  final String? cardHolderName;

  Map<String, dynamic> toJson() => _$AddPaymentMethodRequestToJson(this);
}

/// `POST /payments/process`
@JsonSerializable()
class ProcessPaymentRequest {
  const ProcessPaymentRequest({
    required this.rideId,
    required this.paymentMethodId,
    required this.amount,
  });

  factory ProcessPaymentRequest.fromJson(Map<String, dynamic> json) =>
      _$ProcessPaymentRequestFromJson(json);

  final String rideId;
  final String paymentMethodId;
  final double amount;

  Map<String, dynamic> toJson() => _$ProcessPaymentRequestToJson(this);
}

@JsonSerializable()
class PaymentResultModel {
  const PaymentResultModel({
    required this.transactionId,
    required this.status,
    required this.amount,
    required this.paymentMethod,
    required this.processedAt,
    this.message,
  });

  factory PaymentResultModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentResultModelFromJson(json);

  final String transactionId;
  @PaymentStatusConverter()
  final PaymentStatus status;
  final double amount;
  @PaymentMethodTypeConverter()
  final PaymentMethodType paymentMethod;
  final String? message;
  final DateTime processedAt;

  Map<String, dynamic> toJson() => _$PaymentResultModelToJson(this);
}

/// Item of `GET /payments/history`.
@JsonSerializable()
class PaymentTransactionModel {
  const PaymentTransactionModel({
    required this.id,
    required this.amount,
    required this.status,
    required this.paymentMethod,
    required this.description,
    required this.createdAt,
    this.rideId,
  });

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) =>
      _$PaymentTransactionModelFromJson(json);

  final String id;
  final String? rideId;
  final double amount;
  @PaymentStatusConverter()
  final PaymentStatus status;
  @PaymentMethodTypeConverter()
  final PaymentMethodType paymentMethod;
  final String description;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => _$PaymentTransactionModelToJson(this);
}
