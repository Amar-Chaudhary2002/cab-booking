import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/usecases/wallet_usecases.dart';

part 'wallet_state.dart';

class WalletCubit extends Cubit<WalletState> {
  WalletCubit({
    required this._getBalance,
    required this._getTransactions,
    required this._addMoney,
  }) : super(const WalletState());

  final GetWalletBalance _getBalance;
  final GetWalletTransactions _getTransactions;
  final AddMoneyToWallet _addMoney;
  int _listRequest = 0;

  Future<void> load() async {
    if (state.balance == null) {
      emit(state.copyWith(status: StateStatus.loading));
    }
    final (balance, _) = await (_getBalance(), _loadFirstPage()).wait;
    if (isClosed) return;
    switch (balance) {
      case Err(:final failure):
        emit(
          state.copyWith(
            status: state.balance == null
                ? StateStatus.failure
                : StateStatus.success,
            failure: failure,
          ),
        );
      case Ok(:final value):
        emit(state.copyWith(status: StateStatus.success, balance: value));
    }
  }

  Future<void> filterChanged(TransactionType? filter) async {
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter, clearFilter: filter == null));
    await _loadFirstPage();
  }

  Future<void> _loadFirstPage() async {
    final request = ++_listRequest;
    emit(
      state.copyWith(listStatus: StateStatus.loading, transactions: const []),
    );
    final result = await _getTransactions(
      WalletTransactionsParams(type: state.filter),
    );
    if (isClosed || request != _listRequest) return;
    result.fold(
      (failure) => emit(
        state.copyWith(listStatus: StateStatus.failure, failure: failure),
      ),
      (page) => emit(
        state.copyWith(
          listStatus: StateStatus.success,
          transactions: page.items,
          page: page.page,
          hasMore: page.hasMore,
        ),
      ),
    );
  }

  Future<void> retryTransactions() => _loadFirstPage();

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore) return;
    final request = _listRequest;
    emit(state.copyWith(isLoadingMore: true));
    final result = await _getTransactions(
      WalletTransactionsParams(type: state.filter, page: state.page + 1),
    );
    if (isClosed || request != _listRequest) return;
    result.fold(
      (failure) => emit(
        state.copyWith(isLoadingMore: false, actionError: failure.message),
      ),
      (page) => emit(
        state.copyWith(
          transactions: [...state.transactions, ...page.items],
          page: page.page,
          hasMore: page.hasMore,
          isLoadingMore: false,
        ),
      ),
    );
  }

  /// Returns the failure, if any; on success the balance and list update.
  Future<Failure?> addMoney({
    required double? amount,
    required String? paymentMethodId,
  }) async {
    final result = await _addMoney(
      AddMoneyParams(amount: amount, paymentMethodId: paymentMethodId),
    );
    switch (result) {
      case Err(:final failure):
        return failure;
      case Ok(:final value):
        emit(
          state.copyWith(status: StateStatus.success, balance: value.balance),
        );
        await _loadFirstPage();
        return null;
    }
  }
}
