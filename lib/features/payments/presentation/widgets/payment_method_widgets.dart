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
import '../../domain/entities/payment_method.dart';
import '../../domain/usecases/payment_usecases.dart';
import '../cubit/payment_methods_cubit.dart';

IconData paymentMethodIcon(PaymentMethodType type) => switch (type) {
  PaymentMethodType.cash => Icons.payments_outlined,
  PaymentMethodType.upi => Icons.qr_code_2_rounded,
  PaymentMethodType.wallet => Icons.account_balance_wallet_outlined,
  PaymentMethodType.card => Icons.credit_card_rounded,
};

/// Subtitle for a method: masked detail, or the wallet balance.
String? paymentMethodSubtitle(PaymentMethod method, double? walletBalance) =>
    switch (method.type) {
      PaymentMethodType.wallet =>
        walletBalance == null
            ? 'Balance unavailable'
            : 'Balance ${Formatters.currency(walletBalance)}',
      PaymentMethodType.cash => 'Pay the driver at the end of the trip',
      _ => method.detail,
    };

/// Bottom sheet to choose the payment method for a booking.
abstract final class PaymentMethodPicker {
  static Future<PaymentMethod?> show(BuildContext context) {
    final cubit = context.read<PaymentMethodsCubit>()..loadIfNeeded();
    return AppBottomSheet.show<PaymentMethod>(
      context: context,
      title: 'Payment method',
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const _PickerBody()),
    );
  }
}

class _PickerBody extends StatelessWidget {
  const _PickerBody();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PaymentMethodsCubit>().state;
    final cubit = context.read<PaymentMethodsCubit>();

    if (state.status == StateStatus.loading ||
        state.status == StateStatus.initial) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xxl),
        child: AppLoading(),
      );
    }
    if (state.status == StateStatus.failure) {
      return AppErrorWidget(
        compact: true,
        message: state.errorMessage ?? '',
        onRetry: cubit.load,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<String>(
          groupValue: state.selected?.id,
          onChanged: (id) {
            final method = state.methods.firstWhere((m) => m.id == id);
            cubit.select(method);
            Navigator.of(context).pop(method);
          },
          child: Column(
            children: [
              for (final method in state.methods)
                RadioListTile<String>(
                  value: method.id,
                  secondary: Icon(paymentMethodIcon(method.type)),
                  title: Text(method.label),
                  subtitle: Text(
                    paymentMethodSubtitle(method, state.walletBalance) ?? '',
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: AppSpacing.pagePadding,
          child: AppButton(
            label: 'Add UPI or card',
            icon: Icons.add_rounded,
            variant: AppButtonVariant.outline,
            onPressed: () async {
              final added = await AddPaymentMethodSheet.show(context);
              if (added != null && context.mounted) {
                Navigator.of(context).pop(added);
              }
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// Adds a UPI ID or a demo card reference (brand + last four digits only).
class AddPaymentMethodSheet extends StatefulWidget {
  const AddPaymentMethodSheet({super.key});

  static Future<PaymentMethod?> show(BuildContext context) {
    final cubit = context.read<PaymentMethodsCubit>();
    return AppBottomSheet.show<PaymentMethod>(
      context: context,
      title: 'Add payment method',
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const AddPaymentMethodSheet(),
      ),
    );
  }

  @override
  State<AddPaymentMethodSheet> createState() => _AddPaymentMethodSheetState();
}

class _AddPaymentMethodSheetState extends State<AddPaymentMethodSheet> {
  PaymentMethodType _type = PaymentMethodType.upi;
  final _upi = TextEditingController();
  final _last4 = TextEditingController();
  final _holder = TextEditingController();
  CardBrand? _brand;
  Map<String, String> _errors = const {};
  bool _saving = false;

  @override
  void dispose() {
    _upi.dispose();
    _last4.dispose();
    _holder.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _errors = const {};
    });
    final cubit = context.read<PaymentMethodsCubit>();
    final failure = _type == PaymentMethodType.upi
        ? await cubit.addUpi(_upi.text)
        : await cubit.addCard(
            AddCardParams(
              brand: _brand,
              last4: _last4.text,
              holderName: _holder.text,
            ),
          );
    if (!mounted) return;
    if (failure == null) {
      context.showAppSnackBar(
        'Payment method added',
        tone: SnackBarTone.success,
      );
      Navigator.of(context).pop(cubit.state.selected);
      return;
    }
    setState(() {
      _saving = false;
      _errors = failure is ValidationFailure && failure.fieldErrors.isNotEmpty
          ? failure.fieldErrors
          : {'form': failure.message};
    });
  }

  @override
  Widget build(BuildContext context) {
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
          SegmentedButton<PaymentMethodType>(
            segments: const [
              ButtonSegment(
                value: PaymentMethodType.upi,
                label: Text('UPI'),
                icon: Icon(Icons.qr_code_2_rounded),
              ),
              ButtonSegment(
                value: PaymentMethodType.card,
                label: Text('Card'),
                icon: Icon(Icons.credit_card_rounded),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _errors = const {};
            }),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_type == PaymentMethodType.upi)
            AppTextField(
              controller: _upi,
              label: 'UPI ID',
              hint: 'name@bank',
              keyboardType: TextInputType.emailAddress,
              errorText: _errors['upi_id'],
              autofocus: true,
              onSubmitted: (_) => _save(),
            )
          else ...[
            const _DemoCardNotice(),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final brand in CardBrand.values)
                  ChoiceChip(
                    label: Text(brand.displayName),
                    selected: _brand == brand,
                    onSelected: (_) => setState(() => _brand = brand),
                  ),
              ],
            ),
            if (_errors['card_brand'] != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  _errors['card_brand']!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colors.error,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _last4,
              label: 'Last 4 digits',
              hint: '4242',
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              errorText: _errors['card_last4'],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _holder,
              label: 'Name on card (optional)',
              textCapitalization: TextCapitalization.words,
            ),
          ],
          if (_errors['form'] != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _errors['form']!,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(label: 'Save', isLoading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}

class _DemoCardNotice extends StatelessWidget {
  const _DemoCardNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHigh,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: context.colors.primary, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Demo only: never enter a full card number here. Ryvo stores '
              'just the network and last 4 digits. Real cards would be added '
              "through a certified payment provider's secure form.",
              style: context.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
