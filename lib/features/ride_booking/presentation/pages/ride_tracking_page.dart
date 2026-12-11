import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/map/app_map_view.dart';
import '../../../../core/map/map_models.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/enums/ride_status.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../driver_tracking/presentation/widgets/driver_card.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../payments/presentation/cubit/payment_methods_cubit.dart';
import '../../../payments/presentation/widgets/payment_method_widgets.dart';
import '../../domain/entities/ride_page.dart';
import '../bloc/ride_bloc.dart';
import '../widgets/ride_widgets.dart';

/// Live view of the current ride: searching, driver on the way, trip in
/// progress, then receipt, payment and rating.
class RideTrackingPage extends StatelessWidget {
  const RideTrackingPage({required this.rideId, super.key});

  final String rideId;

  void _leave(BuildContext context) {
    final bloc = context.read<RideBloc>();
    if (bloc.state.isFinished) {
      bloc.add(const RideDismissed());
      context.read<TripPlannerCubit>().clearDestination();
    }
    context.goNamed(AppRoutes.home.name);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RideBloc, RideState>(
      listenWhen: (p, c) =>
          c.actionError != null && p.actionErrorId != c.actionErrorId,
      listener: (context, state) =>
          context.showAppSnackBar(state.actionError!, tone: SnackBarTone.error),
      builder: (context, state) {
        final ride = state.ride;
        if (ride == null || ride.id != rideId) {
          return Scaffold(
            appBar: AppBar(),
            body: AppEmptyWidget(
              icon: Icons.directions_car_outlined,
              title: 'This ride is no longer active',
              message: 'You can find it in your ride history.',
              actionLabel: 'View ride details',
              onAction: () => context.goNamed(
                AppRoutes.rideDetails.name,
                pathParameters: {'rideId': rideId},
              ),
            ),
          );
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave(context);
          },
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(child: _TrackingMap(state: state)),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Material(
                          color: context.colors.surface,
                          shape: const CircleBorder(),
                          elevation: 3,
                          child: IconButton(
                            tooltip: state.isFinished
                                ? 'Close'
                                : 'Back to home',
                            icon: Icon(
                              state.isFinished
                                  ? Icons.close_rounded
                                  : Icons.arrow_back_rounded,
                            ),
                            onPressed: () => _leave(context),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        const Spacer(),
                        // Rides still come from the in-app mock backend.
                        const Flexible(flex: 8, child: _SimulationBadge()),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _Panel(
                    state: state,
                    ride: ride,
                    onLeave: () => _leave(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SimulationBadge extends StatelessWidget {
  const _SimulationBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.science_outlined, size: 14, color: context.colors.primary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              'Simulated driver movement',
              style: context.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingMap extends StatelessWidget {
  const _TrackingMap({required this.state});

  final RideState state;

  @override
  Widget build(BuildContext context) {
    final ride = state.ride!;
    final tracking = state.tracking;
    final pickup = ride.pickup.location;
    final destination = ride.destination.location;
    final driverAt = tracking?.driverLocation;
    final route = state.draft?.estimate.route.route ?? [pickup, destination];

    final List<GeoPoint> focus = switch (ride.status) {
      RideStatus.driverAssigned ||
      RideStatus.driverArriving when driverAt != null => [driverAt, pickup],
      RideStatus.rideStarted when driverAt != null => [driverAt, destination],
      RideStatus.requested ||
      RideStatus.searching ||
      RideStatus.driverArrived ||
      RideStatus.driverNotFound => [pickup],
      _ => [pickup, destination],
    };

    return AppMapView(
      camera: focus.length == 1
          ? CenteredCamera(focus.single, zoom: 16)
          : FitPointsCamera(focus, padding: 80),
      polylines: [MapPolyline(id: 'route', points: route)],
      markers: [
        MapMarker(id: 'pickup', position: pickup, kind: MapMarkerKind.pickup),
        MapMarker(
          id: 'destination',
          position: destination,
          kind: MapMarkerKind.destination,
        ),
        if (driverAt != null && ride.status.hasDriver)
          MapMarker(
            id: 'driver',
            position: driverAt,
            kind: MapMarkerKind.driver,
            rotation: tracking?.heading ?? 0,
          ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.state,
    required this.ride,
    required this.onLeave,
  });

  final RideState state;
  final Ride ride;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.66;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Material(
        color: context.colors.surface,
        borderRadius: AppRadius.xlTop,
        elevation: 8,
        shadowColor: context.semanticColors.shadow,
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.lg,
            ),
            child: AnimatedSize(
              duration: AppDurations.medium,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.connectionLost && state.hasActiveRide)
                    const _ConnectionBanner(),
                  switch (state.phase) {
                    RidePhase.completed => _CompletedSection(
                      state: state,
                      onDone: onLeave,
                    ),
                    RidePhase.cancelled => _EndedSection(
                      icon: Icons.cancel_outlined,
                      title: 'Ride cancelled',
                      message: ride.cancellationReason == null
                          ? 'No charge was made.'
                          : '${ride.cancellationReason}. No charge was made.',
                      primaryLabel: 'Done',
                      onPrimary: onLeave,
                    ),
                    RidePhase.noDriver => _NoDriverSection(
                      state: state,
                      onLeave: onLeave,
                    ),
                    _ => _ActiveSection(state: state, ride: ride),
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Reconnecting… showing the last known status',
            style: context.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ActiveSection extends StatelessWidget {
  const _ActiveSection({required this.state, required this.ride});

  final RideState state;
  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final tracking = state.tracking;
    final eta = tracking?.etaMinutes;
    final driver = ride.driver;

    if (!ride.status.hasDriver) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: _SearchPulse()),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Finding your ${ride.category.displayName}',
            textAlign: TextAlign.center,
            style: context.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Matching you with a nearby driver…',
            textAlign: TextAlign.center,
            style: context.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          _CancelButton(state: state, label: 'Cancel request'),
        ],
      );
    }

    final (title, subtitle) = switch (ride.status) {
      RideStatus.driverAssigned || RideStatus.driverArriving => (
        eta == null || eta <= 1
            ? 'Driver arriving now'
            : 'Driver arriving in $eta min',
        'Meet at ${ride.pickup.name}',
      ),
      RideStatus.driverArrived => (
        'Your driver has arrived',
        'Meet at ${ride.pickup.name} and share your PIN',
      ),
      _ => (
        eta == null ? 'On your way' : '$eta min to destination',
        'Heading to ${ride.destination.name}',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(title, style: context.textTheme.titleLarge),
                  ),
                  Text(subtitle, style: context.textTheme.bodyMedium),
                ],
              ),
            ),
            if (ride.status != RideStatus.rideStarted && ride.rideOtp != null)
              _PinBadge(pin: ride.rideOtp!),
          ],
        ),
        if (ride.status == RideStatus.rideStarted) ...[
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: tracking?.progress ?? 0,
              minHeight: 6,
            ),
          ),
          if (tracking?.distanceRemainingKm != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${Formatters.distance(tracking!.distanceRemainingKm!)} remaining',
              style: context.textTheme.bodySmall,
            ),
          ],
        ],
        const Divider(height: AppSpacing.xxl),
        if (driver != null) DriverCard(driver: driver),
        const SizedBox(height: AppSpacing.md),
        RouteSummary(pickup: ride.pickup, destination: ride.destination),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Icon(paymentMethodIcon(ride.paymentMethod), size: 18),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '${ride.paymentMethod.displayName} · '
                '${Formatters.currency(ride.fare.total)} estimated',
                style: context.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        if (ride.status.isCancellable) ...[
          const SizedBox(height: AppSpacing.lg),
          _CancelButton(state: state, label: 'Cancel ride'),
        ],
      ],
    );
  }
}

class _PinBadge extends StatelessWidget {
  const _PinBadge({required this.pin});

  final String pin;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ride PIN ${pin.split('').join(' ')}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.colors.primaryContainer,
          borderRadius: AppRadius.mdAll,
        ),
        child: Column(
          children: [
            Text('PIN', style: context.textTheme.labelSmall),
            Text(
              pin,
              style: context.textTheme.titleLarge?.copyWith(
                letterSpacing: 3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelButton extends StatelessWidget {
  const _CancelButton({required this.state, required this.label});

  final RideState state;
  final String label;

  Future<void> _confirm(BuildContext context) async {
    final reason = await AppBottomSheet.show<String>(
      context: context,
      title: 'Why are you cancelling?',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final reason in CancellationReasons.all)
            ListTile(
              title: Text(reason),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(sheetContext).pop(reason),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Text(
              'Cancelling is free until your trip starts.',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
    if (reason != null && context.mounted) {
      context.read<RideBloc>().add(RideCancelRequested(reason));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      variant: AppButtonVariant.outline,
      isLoading: state.isCancelling,
      onPressed: () => _confirm(context),
    );
  }
}

/// Expanding rings while the driver search runs.
class _SearchPulse extends StatefulWidget {
  const _SearchPulse();

  @override
  State<_SearchPulse> createState() => _SearchPulseState();
}

class _SearchPulseState extends State<_SearchPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Searching for drivers',
      child: SizedBox.square(
        dimension: 96,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Stack(
            alignment: Alignment.center,
            children: [
              if (!reduceMotion)
                for (final offset in const [0.0, 0.5])
                  Builder(
                    builder: (context) {
                      final t = (_controller.value + offset) % 1;
                      return Container(
                        width: 32 + 64 * t,
                        height: 32 + 64 * t,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(alpha: 0.25 * (1 - t)),
                        ),
                      );
                    },
                  ),
              child!,
            ],
          ),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: color,
            child: Icon(Icons.search_rounded, color: context.colors.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _NoDriverSection extends StatelessWidget {
  const _NoDriverSection({required this.state, required this.onLeave});

  final RideState state;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final canRetry = state.draft != null;
    return _EndedSection(
      icon: Icons.person_search_outlined,
      title: 'No drivers available',
      message:
          'All nearby ${state.ride!.category.displayName} drivers are busy. '
          "You haven't been charged.",
      primaryLabel: canRetry ? 'Try again' : 'Choose a ride',
      onPrimary: canRetry
          ? () => context.read<RideBloc>().add(const RideRetryRequested())
          : () {
              context.read<RideBloc>().add(const RideDismissed());
              context
                ..goNamed(AppRoutes.home.name)
                ..pushNamed(AppRoutes.rideSelection.name);
            },
      primaryLoading: state.isBusy,
      secondaryLabel: 'Back to home',
      onSecondary: onLeave,
      extra: canRetry
          ? TextButton(
              onPressed: () {
                context.read<RideBloc>().add(const RideDismissed());
                context
                  ..goNamed(AppRoutes.home.name)
                  ..pushNamed(AppRoutes.rideSelection.name);
              },
              child: const Text('Choose a different ride'),
            )
          : null,
    );
  }
}

class _EndedSection extends StatelessWidget {
  const _EndedSection({
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryLoading = false,
    this.secondaryLabel,
    this.onSecondary,
    this.extra,
  });

  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final bool primaryLoading;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, size: 48, color: context.colors.onSurfaceVariant),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: primaryLabel,
          isLoading: primaryLoading,
          onPressed: onPrimary,
        ),
        if (secondaryLabel != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: secondaryLabel!,
            variant: AppButtonVariant.outline,
            onPressed: primaryLoading ? null : onSecondary,
          ),
        ],
        ?extra,
      ],
    );
  }
}

class _CompletedSection extends StatelessWidget {
  const _CompletedSection({required this.state, required this.onDone});

  final RideState state;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final ride = state.ride!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.check_circle_rounded,
          size: 48,
          color: context.semanticColors.success,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          "You've arrived",
          textAlign: TextAlign.center,
          style: context.textTheme.titleLarge,
        ),
        Text(
          ride.destination.name,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        _PaymentStatusCard(state: state),
        const SizedBox(height: AppSpacing.md),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Fare breakdown'),
          childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
          children: [FareBreakdownView(fare: ride.fare)],
        ),
        const Divider(),
        _RatingSection(state: state),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Done',
          onPressed: state.payment == RidePaymentStatus.processing
              ? null
              : onDone,
        ),
      ],
    );
  }
}

class _PaymentStatusCard extends StatelessWidget {
  const _PaymentStatusCard({required this.state});

  final RideState state;

  Future<void> _payAnotherWay(BuildContext context) async {
    final method = await PaymentMethodPicker.show(context);
    if (method != null && context.mounted) {
      context.read<RideBloc>().add(RidePaymentRequested(method: method));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = state.ride!;
    final total = Formatters.currency(ride.fare.total);
    final semantic = context.semanticColors;

    final Widget content = switch (state.payment) {
      RidePaymentStatus.pending || RidePaymentStatus.processing => Row(
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Processing $total via ${ride.paymentMethod.displayName}…',
            ),
          ),
        ],
      ),
      RidePaymentStatus.paid => Row(
        children: [
          Icon(Icons.verified_rounded, color: semantic.success),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ride.paymentMethod == PaymentMethodType.cash
                      ? 'Pay $total in cash'
                      : 'Paid $total',
                  style: context.textTheme.titleMedium,
                ),
                Text(
                  state.paymentResult?.message ??
                      'via ${ride.paymentMethod.displayName}',
                  style: context.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
      RidePaymentStatus.failed => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline_rounded, color: context.colors.error),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  state.paymentError ?? 'Payment failed.',
                  style: context.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Try again',
                  size: AppButtonSize.small,
                  onPressed: () => context.read<RideBloc>().add(
                    const RidePaymentRequested(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'Pay another way',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.outline,
                  onPressed: () => _payAnotherWay(context),
                ),
              ),
            ],
          ),
        ],
      ),
    };

    return BlocListener<RideBloc, RideState>(
      listenWhen: (p, c) =>
          p.payment != c.payment && c.payment == RidePaymentStatus.paid,
      // Wallet payments change the balance shown elsewhere.
      listener: (context, _) =>
          context.read<PaymentMethodsCubit>().refreshBalance(),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerHigh,
          borderRadius: AppRadius.mdAll,
        ),
        child: Semantics(liveRegion: true, child: content),
      ),
    );
  }
}

class _RatingSection extends StatefulWidget {
  const _RatingSection({required this.state});

  final RideState state;

  @override
  State<_RatingSection> createState() => _RatingSectionState();
}

class _RatingSectionState extends State<_RatingSection> {
  int _stars = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.state.ride!;
    final driverName = ride.driver?.name.split(' ').first ?? 'your driver';

    if (widget.state.rating == RideRatingStatus.submitted ||
        ride.rating != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          children: [
            StarRatingInput(
              value: ride.rating ?? _stars,
              onChanged: null,
              size: 28,
            ),
            Text(
              'Thanks for rating $driverName!',
              style: context.textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final submitting = widget.state.rating == RideRatingStatus.submitting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text(
          'How was your ride with $driverName?',
          textAlign: TextAlign.center,
          style: context.textTheme.titleSmall,
        ),
        Center(
          child: StarRatingInput(
            value: _stars,
            onChanged: submitting ? null : (v) => setState(() => _stars = v),
          ),
        ),
        if (_stars > 0) ...[
          AppTextField(
            controller: _comment,
            label: 'Add a comment (optional)',
            maxLength: 250,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Submit rating',
            variant: AppButtonVariant.secondary,
            isLoading: submitting,
            onPressed: () => context.read<RideBloc>().add(
              RideRatingSubmitted(rating: _stars, comment: _comment.text),
            ),
          ),
        ],
      ],
    );
  }
}
