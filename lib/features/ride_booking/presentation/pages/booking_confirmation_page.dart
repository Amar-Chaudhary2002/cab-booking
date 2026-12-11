import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/ride_category_icon.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../payments/presentation/cubit/payment_methods_cubit.dart';
import '../../../payments/presentation/widgets/payment_method_widgets.dart';
import '../../domain/entities/fare_estimate.dart';
import '../bloc/ride_bloc.dart';
import '../widgets/ride_widgets.dart';

/// Step 2 of booking: review everything, then confirm.
///
/// Pops `true` when prices are stale, so the selection screen re-estimates.
class BookingConfirmationPage extends StatefulWidget {
  const BookingConfirmationPage({required this.draft, super.key});

  final BookingDraft draft;

  @override
  State<BookingConfirmationPage> createState() =>
      _BookingConfirmationPageState();
}

class _BookingConfirmationPageState extends State<BookingConfirmationPage> {
  late BookingDraft _draft = widget.draft;

  Future<void> _changePayment() async {
    final method = await PaymentMethodPicker.show(context);
    if (method != null && mounted) {
      setState(() => _draft = _draft.withPaymentMethod(method));
    }
  }

  Future<void> _discard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: const Text('Your trip details will be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep booking'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) {
      context.read<TripPlannerCubit>().clearDestination();
      context.goNamed(AppRoutes.home.name);
    }
  }

  void _onRideChanged(BuildContext context, RideState state) {
    if (state.phase == RidePhase.active && state.ride != null) {
      context.goNamed(
        AppRoutes.rideTracking.name,
        pathParameters: {'rideId': state.ride!.id},
      );
      return;
    }
    final failure = state.bookingFailure;
    if (failure == null) return;
    final code = failure is BusinessFailure ? failure.code : null;
    switch (code) {
      case 'ESTIMATE_EXPIRED':
      case 'CATEGORY_UNAVAILABLE':
        context.showAppSnackBar(failure.message, tone: SnackBarTone.error);
        context.pop(true);
      case 'RIDE_IN_PROGRESS':
        context.read<RideBloc>()
          ..add(const RideDismissed())
          ..add(const RideResumeRequested());
        context.showAppSnackBar(failure.message, tone: SnackBarTone.error);
        context.goNamed(AppRoutes.home.name);
      default:
        context.showAppSnackBar(failure.message, tone: SnackBarTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final option = draft.option;
    final route = draft.estimate.route;
    final walletBalance = context.select(
      (PaymentMethodsCubit c) => c.state.walletBalance,
    );

    return BlocConsumer<RideBloc, RideState>(
      listenWhen: (p, c) =>
          (c.phase == RidePhase.active && p.phase != RidePhase.active) ||
          (c.bookingFailure != null && p.bookingFailure != c.bookingFailure),
      listener: _onRideChanged,
      builder: (context, ride) {
        final booking = ride.isBusy;
        return Scaffold(
          appBar: AppBar(title: const Text('Confirm booking')),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              AppCard(
                child: RouteSummary(
                  pickup: draft.pickup,
                  destination: draft.destination,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Row(
                  children: [
                    Icon(
                      option.category.icon,
                      size: 36,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            option.category.displayName,
                            style: context.textTheme.titleMedium,
                          ),
                          Text(
                            'Pickup in about ${option.etaMinutes} min · '
                            '${Formatters.distance(route.distanceKm)} · '
                            '${Formatters.duration(route.durationMinutes)}',
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Fare breakdown', style: context.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    FareBreakdownView(
                      fare: option.fare,
                      totalLabel: 'Estimated total',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(paymentMethodIcon(draft.paymentMethod.type)),
                  title: Text(draft.paymentMethod.label),
                  subtitle: Text(
                    paymentMethodSubtitle(draft.paymentMethod, walletBalance) ??
                        '',
                  ),
                  trailing: const Text('Change'),
                  onTap: booking ? null : _changePayment,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'The final fare may vary slightly with route and waiting time. '
                'Cancelling is free until your trip starts.',
                style: context.textTheme.bodySmall,
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: 'Confirm booking',
                    isLoading: booking,
                    onPressed: () => context.read<RideBloc>().add(
                      RideBookingSubmitted(draft),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Edit',
                          variant: AppButtonVariant.outline,
                          onPressed: booking ? null : () => context.pop(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppButton(
                          label: 'Cancel',
                          variant: AppButtonVariant.text,
                          onPressed: booking ? null : _discard,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
