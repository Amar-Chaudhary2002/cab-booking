part of 'payment_methods_cubit.dart';

class PaymentMethodsState extends Equatable {
  const PaymentMethodsState({
    this.status = StateStatus.initial,
    this.methods = const [],
    this.selectedId,
    this.walletBalance,
    this.failure,
  });

  final StateStatus status;
  final List<PaymentMethod> methods;

  /// The method chosen for the next booking.
  final String? selectedId;

  /// Null when the balance could not be loaded.
  final double? walletBalance;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  /// The chosen method, else the account default, else the first.
  PaymentMethod? get selected =>
      methods.where((m) => m.id == selectedId).firstOrNull ??
      methods.where((m) => m.isDefault).firstOrNull ??
      methods.firstOrNull;

  List<PaymentMethod> get topUpMethods =>
      methods.where((m) => m.canTopUpWallet).toList();

  PaymentMethodsState copyWith({
    StateStatus? status,
    List<PaymentMethod>? methods,
    String? selectedId,
    double? walletBalance,
    bool clearBalance = false,
    Failure? failure,
  }) {
    return PaymentMethodsState(
      status: status ?? this.status,
      methods: methods ?? this.methods,
      selectedId: selectedId ?? this.selectedId,
      walletBalance: clearBalance ? null : walletBalance ?? this.walletBalance,
      failure: failure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    methods,
    selectedId,
    walletBalance,
    failure,
  ];
}
