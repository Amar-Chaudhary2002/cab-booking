import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../payments/domain/entities/payment_method.dart';
import '../../../payments/presentation/cubit/payment_methods_cubit.dart';
import '../../../payments/presentation/widgets/payment_method_widgets.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/usecases/wallet_usecases.dart';
import '../cubit/wallet_cubit.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<WalletCubit>().load();
    context.read<PaymentMethodsCubit>().loadIfNeeded();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) {
        context.read<WalletCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _addMoney() async {
    final added = await AppBottomSheet.show<bool>(
      context: context,
      title: 'Add money',
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<WalletCubit>()),
          BlocProvider.value(value: context.read<PaymentMethodsCubit>()),
        ],
        child: const _AddMoneySheet(),
      ),
    );
    if ((added ?? false) && mounted) {
      await context.read<PaymentMethodsCubit>().refreshBalance();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WalletCubit, WalletState>(
      listenWhen: (p, c) =>
          c.actionError != null && p.actionError != c.actionError,
      listener: (context, state) =>
          context.showAppSnackBar(state.actionError!, tone: SnackBarTone.error),
      builder: (context, state) {
        final cubit = context.read<WalletCubit>();
        return Scaffold(
          appBar: AppBar(title: const Text('Wallet')),
          body: switch (state.status) {
            StateStatus.initial || StateStatus.loading => const AppLoading(),
            StateStatus.failure => AppErrorWidget(
              message: state.errorMessage ?? '',
              onRetry: cubit.load,
            ),
            StateStatus.success || StateStatus.empty => RefreshIndicator(
              onRefresh: cubit.load,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _BalanceCard(
                      balance: state.balance!,
                      onAddMoney: _addMoney,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.lg,
                        AppSpacing.page,
                        AppSpacing.sm,
                      ),
                      child: SegmentedButton<TransactionType?>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: null, label: Text('All')),
                          ButtonSegment(
                            value: TransactionType.credit,
                            label: Text('Credits'),
                          ),
                          ButtonSegment(
                            value: TransactionType.debit,
                            label: Text('Debits'),
                          ),
                        ],
                        selected: {state.filter},
                        onSelectionChanged: (s) => cubit.filterChanged(s.first),
                      ),
                    ),
                  ),
                  ..._transactions(context, state),
                ],
              ),
            ),
          },
        );
      },
    );
  }

  List<Widget> _transactions(BuildContext context, WalletState state) {
    final cubit = context.read<WalletCubit>();
    switch (state.listStatus) {
      case StateStatus.initial:
      case StateStatus.loading:
        return const [
          SliverPadding(
            padding: EdgeInsets.all(AppSpacing.page),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  AppSkeleton(height: 48),
                  SizedBox(height: AppSpacing.md),
                  AppSkeleton(height: 48),
                ],
              ),
            ),
          ),
        ];
      case StateStatus.failure:
        return [
          SliverToBoxAdapter(
            child: AppErrorWidget(
              compact: true,
              message: state.errorMessage ?? '',
              onRetry: cubit.retryTransactions,
            ),
          ),
        ];
      case StateStatus.empty:
      case StateStatus.success when state.transactions.isEmpty:
        return [
          SliverToBoxAdapter(
            child: AppEmptyWidget(
              compact: true,
              icon: Icons.receipt_long_outlined,
              title: switch (state.filter) {
                TransactionType.credit => 'No credits yet',
                TransactionType.debit => 'No debits yet',
                null => 'No transactions yet',
              },
              message: 'Top-ups, ride payments and cashback appear here.',
            ),
          ),
        ];
      case StateStatus.success:
        return [
          SliverList.separated(
            itemCount:
                state.transactions.length + (state.isLoadingMore ? 1 : 0),
            separatorBuilder: (_, _) => const Divider(indent: 72),
            itemBuilder: (context, index) {
              if (index >= state.transactions.length) {
                return const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _TransactionTile(state.transactions[index]);
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
        ];
    }
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.onAddMoney});

  final WalletBalance balance;
  final VoidCallback onAddMoney;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Container(
      margin: AppSpacing.pagePadding,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        gradient: LinearGradient(
          colors: [scheme.primary, scheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ryvo Wallet balance',
            style: context.textTheme.labelLarge?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            label:
                'Balance ${Formatters.currency(balance.amount, precise: true)}',
            excludeSemantics: true,
            child: Text(
              Formatters.currency(balance.amount, precise: true),
              style: context.textTheme.displaySmall?.copyWith(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.tonalIcon(
            onPressed: onAddMoney,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add money'),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile(this.transaction);

  final WalletTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final credit = transaction.isCredit;
    final color = credit ? semantic.success : context.colors.onSurface;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: (credit ? semantic.success : context.colors.outline)
            .withValues(alpha: 0.15),
        child: Icon(
          credit ? Icons.south_west_rounded : Icons.north_east_rounded,
          color: credit ? semantic.success : context.colors.onSurfaceVariant,
          size: 20,
        ),
      ),
      title: Text(transaction.description, maxLines: 2),
      subtitle: Text(
        '${Formatters.relativeDateTime(transaction.createdAt)} · '
        'Balance ${Formatters.currency(transaction.balanceAfter)}',
      ),
      trailing: Text(
        '${credit ? '+' : '−'}${Formatters.currency(transaction.amount)}',
        style: context.textTheme.titleSmall?.copyWith(color: color),
      ),
    );
  }
}

class _AddMoneySheet extends StatefulWidget {
  const _AddMoneySheet();

  @override
  State<_AddMoneySheet> createState() => _AddMoneySheetState();
}

class _AddMoneySheetState extends State<_AddMoneySheet> {
  static const List<int> _presets = [100, 200, 500, 1000];
  final _amount = TextEditingController();
  PaymentMethod? _method;
  Map<String, String> _errors = const {};
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    final methods = context.read<PaymentMethodsCubit>().state.topUpMethods;
    _method = methods.firstOrNull;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _processing = true;
      _errors = const {};
    });
    final failure = await context.read<WalletCubit>().addMoney(
      amount: double.tryParse(_amount.text.trim()),
      paymentMethodId: _method?.id,
    );
    if (!mounted) return;
    if (failure == null) {
      context.showAppSnackBar(
        'Money added to your wallet',
        tone: SnackBarTone.success,
      );
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _processing = false;
      _errors = failure is ValidationFailure && failure.fieldErrors.isNotEmpty
          ? failure.fieldErrors
          : {'form': failure.message};
    });
  }

  @override
  Widget build(BuildContext context) {
    final methods = context.watch<PaymentMethodsCubit>().state.topUpMethods;
    _method ??= methods.firstOrNull;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _amount,
            label: 'Amount (₹)',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            errorText: _errors['amount'],
            helperText:
                '₹${AddMoneyToWallet.minAmount.toInt()} to '
                '₹${AddMoneyToWallet.maxAmount.toInt()}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final preset in _presets)
                ActionChip(
                  label: Text('+ ₹$preset'),
                  onPressed: () => setState(() => _amount.text = '$preset'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Pay with', style: context.textTheme.titleSmall),
          if (methods.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: AppButton(
                label: 'Add UPI or card',
                icon: Icons.add_rounded,
                variant: AppButtonVariant.outline,
                onPressed: () async {
                  final added = await AddPaymentMethodSheet.show(context);
                  if (added != null && mounted) setState(() => _method = added);
                },
              ),
            )
          else
            RadioGroup<String>(
              groupValue: _method?.id,
              onChanged: (id) => setState(
                () => _method = methods.firstWhere((m) => m.id == id),
              ),
              child: Column(
                children: [
                  for (final m in methods)
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: m.id,
                      secondary: Icon(paymentMethodIcon(m.type)),
                      title: Text(m.title),
                    ),
                ],
              ),
            ),
          if (_errors['payment_method_id'] != null || _errors['form'] != null)
            Text(
              _errors['payment_method_id'] ?? _errors['form']!,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Simulated top-up: no money is charged.',
            style: context.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Add money',
            isLoading: _processing,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
