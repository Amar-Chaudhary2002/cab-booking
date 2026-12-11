import 'package:equatable/equatable.dart';

import '../../../../shared/enums/app_enums.dart';

class PaymentMethod extends Equatable {
  const PaymentMethod({
    required this.id,
    required this.type,
    required this.label,
    required this.isDefault,
    this.detail,
  });

  final String id;
  final PaymentMethodType type;
  final String label;

  /// Masked detail (`•••• 4242`, `name@bank`); never a full card number.
  final String? detail;
  final bool isDefault;

  /// Methods that can fund a wallet top-up.
  bool get canTopUpWallet =>
      type == PaymentMethodType.upi || type == PaymentMethodType.card;

  String get title => detail == null ? label : '$label · $detail';

  @override
  List<Object?> get props => [id, type, label, detail, isDefault];
}

class PaymentResult extends Equatable {
  const PaymentResult({
    required this.transactionId,
    required this.status,
    required this.amount,
    required this.method,
    required this.processedAt,
    this.message,
  });

  final String transactionId;
  final PaymentStatus status;
  final double amount;
  final PaymentMethodType method;
  final DateTime processedAt;
  final String? message;

  bool get isSuccessful => status == PaymentStatus.success;

  @override
  List<Object?> get props => [
    transactionId,
    status,
    amount,
    method,
    processedAt,
    message,
  ];
}

/// Card networks the demo card form offers.
enum CardBrand {
  visa('Visa'),
  mastercard('Mastercard'),
  rupay('RuPay'),
  amex('Amex');

  const CardBrand(this.displayName);

  final String displayName;
}
