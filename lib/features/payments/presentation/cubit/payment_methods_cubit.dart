import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../wallet/domain/usecases/wallet_usecases.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/usecases/payment_usecases.dart';

part 'payment_methods_state.dart';

/// The user's payment methods, the one chosen for booking, and the wallet
/// balance shown next to the wallet option. Shared by booking, wallet and
/// account screens.
class PaymentMethodsCubit extends Cubit<PaymentMethodsState> {
  PaymentMethodsCubit({
    required GetPaymentMethods getPaymentMethods,
    required AddUpiMethod addUpiMethod,
    required AddCardMethod addCardMethod,
    required GetWalletBalance getWalletBalance,
  }) : _getMethods = getPaymentMethods,
       _addUpi = addUpiMethod,
       _addCard = addCardMethod,
       _getBalance = getWalletBalance,
       super(const PaymentMethodsState());

  final GetPaymentMethods _getMethods;
  final AddUpiMethod _addUpi;
  final AddCardMethod _addCard;
  final GetWalletBalance _getBalance;

  Future<void> loadIfNeeded() async {
    if (state.status == StateStatus.initial ||
        state.status == StateStatus.failure) {
      await load();
    }
  }

  Future<void> load() async {
    if (state.status == StateStatus.loading) return;
    if (state.methods.isEmpty) {
      emit(state.copyWith(status: StateStatus.loading));
    }
    final (methods, balance) = await (_getMethods(), _getBalance()).wait;

    switch (methods) {
      case Err(:final failure):
        emit(
          state.copyWith(
            status: state.methods.isEmpty
                ? StateStatus.failure
                : StateStatus.success,
            failure: failure,
          ),
        );
      case Ok(value: final list):
        emit(
          state.copyWith(
            status: StateStatus.success,
            methods: list,
            walletBalance: balance.valueOrNull?.amount,
            clearBalance: balance.isErr,
          ),
        );
    }
  }

  Future<void> refreshBalance() async {
    final result = await _getBalance();
    if (result case Ok(:final value)) {
      emit(state.copyWith(walletBalance: value.amount));
    }
  }

  void select(PaymentMethod method) =>
      emit(state.copyWith(selectedId: method.id));

  /// Adds a UPI ID and selects it. Returns the failure, if any.
  Future<Failure?> addUpi(String upiId) => _added(_addUpi(upiId));

  Future<Failure?> addCard(AddCardParams params) => _added(_addCard(params));

  Future<Failure?> _added(Future<PaymentMethod> call) async {
    final result = await call;
    switch (result) {
      case Err(:final failure):
        return failure;
      case Ok(value: final method):
        emit(
          state.copyWith(
            status: StateStatus.success,
            methods: [...state.methods, method],
            selectedId: method.id,
          ),
        );
        return null;
    }
  }

  void reset() => emit(const PaymentMethodsState());
}
