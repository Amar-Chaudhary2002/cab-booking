part of 'wallet_cubit.dart';

class WalletState extends Equatable {
  const WalletState({
    this.status = StateStatus.initial,
    this.balance,
    this.filter,
    this.transactions = const [],
    this.listStatus = StateStatus.initial,
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
    this.actionError,
  });

  final StateStatus status;
  final WalletBalance? balance;

  /// Null shows credits and debits.
  final TransactionType? filter;
  final List<WalletTransaction> transactions;
  final StateStatus listStatus;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;
  final String? actionError;

  WalletState copyWith({
    StateStatus? status,
    WalletBalance? balance,
    TransactionType? filter,
    bool clearFilter = false,
    List<WalletTransaction>? transactions,
    StateStatus? listStatus,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    Failure? failure,
    String? actionError,
  }) {
    return WalletState(
      status: status ?? this.status,
      balance: balance ?? this.balance,
      filter: clearFilter ? null : filter ?? this.filter,
      transactions: transactions ?? this.transactions,
      listStatus: listStatus ?? this.listStatus,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: failure,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    balance,
    filter,
    transactions,
    listStatus,
    page,
    hasMore,
    isLoadingMore,
    failure,
    actionError,
  ];
}
