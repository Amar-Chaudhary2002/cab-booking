import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../cubit/payment_methods_cubit.dart';
import '../widgets/payment_method_widgets.dart';

class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  @override
  void initState() {
    super.initState();
    context.read<PaymentMethodsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PaymentMethodsCubit>().state;
    final cubit = context.read<PaymentMethodsCubit>();

    return Scaffold(
      appBar: AppBar(title: const Text('Payment methods')),
      body: switch (state.status) {
        StateStatus.initial || StateStatus.loading => const AppLoading(),
        StateStatus.failure => AppErrorWidget(
          message: state.errorMessage ?? '',
          onRetry: cubit.load,
        ),
        StateStatus.success || StateStatus.empty => RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            children: [
              for (final method in state.methods)
                ListTile(
                  leading: Icon(paymentMethodIcon(method.type)),
                  title: Text(method.label),
                  subtitle: Text(
                    paymentMethodSubtitle(method, state.walletBalance) ?? '',
                  ),
                  trailing: method.id == state.selected?.id
                      ? const Chip(label: Text('Preferred'))
                      : TextButton(
                          onPressed: () => cubit.select(method),
                          child: const Text('Use for rides'),
                        ),
                ),
              Padding(
                padding: AppSpacing.pagePadding,
                child: AppButton(
                  label: 'Add UPI or card',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: () => AddPaymentMethodSheet.show(context),
                ),
              ),
            ],
          ),
        ),
      },
    );
  }
}
