import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/map/app_map_view.dart';
import '../../../../core/map/map_models.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/ride_category_icon.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../payments/presentation/cubit/payment_methods_cubit.dart';
import '../../../payments/presentation/widgets/payment_method_widgets.dart';
import '../../domain/entities/fare_estimate.dart';
import '../bloc/ride_bloc.dart';
import '../cubit/ride_selection_cubit.dart';

/// Step 1 of booking: compare ride types for the planned trip.
class RideSelectionPage extends StatefulWidget {
  const RideSelectionPage({super.key});

  @override
  State<RideSelectionPage> createState() => _RideSelectionPageState();
}

class _RideSelectionPageState extends State<RideSelectionPage> {
  @override
  void initState() {
    super.initState();
    _load();
    context.read<PaymentMethodsCubit>().load();
  }

  void _load() {
    final trip = context.read<TripPlannerCubit>().state;
    if (!trip.isReady) return;
    context.read<RideSelectionCubit>().load(
      pickup: trip.pickup!,
      destination: trip.destination!,
      preferred: trip.preferredCategory,
    );
  }

  Future<void> _continue(RideSelectionState selection) async {
    final trip = context.read<TripPlannerCubit>().state;
    final method = context.read<PaymentMethodsCubit>().state.selected;
    final option = selection.selectedOption;
    if (method == null || option == null) return;

    context.read<TripPlannerCubit>().preferCategory(option.category);
    final refresh = await context.pushNamed<bool>(
      AppRoutes.bookingConfirmation.name,
      extra: BookingDraft(
        pickup: trip.pickup!,
        destination: trip.destination!,
        estimate: selection.estimate!,
        option: option,
        paymentMethod: method,
      ),
    );
    // Confirmation reports stale prices: fetch a fresh estimate.
    if ((refresh ?? false) && mounted) {
      await context.read<RideSelectionCubit>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripPlannerCubit>().state;
    final ride = context.watch<RideBloc>().state;

    if (ride.hasActiveRide && ride.ride != null) {
      return _Blocked(
        title: 'You already have a ride',
        message: 'Finish or cancel your current ride before booking another.',
        actionLabel: 'View current ride',
        onAction: () => context.goNamed(
          AppRoutes.rideTracking.name,
          pathParameters: {'rideId': ride.ride!.id},
        ),
      );
    }
    if (!trip.isReady) {
      return _Blocked(
        title: 'Where are you going?',
        message: 'Choose a pickup and destination to see ride options.',
        actionLabel: 'Back to home',
        onAction: () => context.goNamed(AppRoutes.home.name),
      );
    }

    return BlocBuilder<RideSelectionCubit, RideSelectionState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Choose a ride')),
          body: Column(
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.3,
                child: _RouteMap(trip: trip, state: state),
              ),
              Expanded(
                child: switch (state.status) {
                  StateStatus.initial ||
                  StateStatus.loading => const _OptionsSkeleton(),
                  StateStatus.failure => AppErrorWidget(
                    title: "Couldn't get prices",
                    message: state.errorMessage ?? '',
                    onRetry: context.read<RideSelectionCubit>().refresh,
                  ),
                  StateStatus.success ||
                  StateStatus.empty => _Options(state: state),
                },
              ),
            ],
          ),
          bottomNavigationBar: state.status == StateStatus.success
              ? _BottomBar(state: state, onContinue: () => _continue(state))
              : null,
        );
      },
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap({required this.trip, required this.state});

  final TripPlannerState trip;
  final RideSelectionState state;

  @override
  Widget build(BuildContext context) {
    final route =
        state.estimate?.route.route ??
        [trip.pickup!.location, trip.destination!.location];
    return AppMapView(
      camera: FitPointsCamera(route, padding: 48),
      polylines: [MapPolyline(id: 'route', points: route)],
      markers: [
        MapMarker(
          id: 'pickup',
          position: trip.pickup!.location,
          kind: MapMarkerKind.pickup,
        ),
        MapMarker(
          id: 'destination',
          position: trip.destination!.location,
          kind: MapMarkerKind.destination,
          label: trip.destination!.name,
        ),
        for (final d in state.nearbyDrivers)
          MapMarker(
            id: d.id,
            position: d.location,
            kind: MapMarkerKind.nearbyDriver,
            rotation: d.heading,
          ),
      ],
    );
  }
}

class _Options extends StatelessWidget {
  const _Options({required this.state});

  final RideSelectionState state;

  @override
  Widget build(BuildContext context) {
    final estimate = state.estimate!;
    final route = estimate.route;
    return RefreshIndicator(
      onRefresh: context.read<RideSelectionCubit>().refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        children: [
          Text(
            '${Formatters.distance(route.distanceKm)} · about '
            '${Formatters.duration(route.durationMinutes)}',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          if (estimate.hasSurge) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: context.semanticColors.warningContainer,
                borderRadius: AppRadius.mdAll,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.trending_up_rounded,
                    color: context.semanticColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Fares are ${route.surgeMultiplier}× right now due to '
                      'high demand.',
                      style: context.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final option in estimate.options) ...[
            _OptionCard(
              option: option,
              selected: option.category == state.selected,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.option, required this.selected});

  final RideOption option;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final category = option.category;
    final muted = !option.available;
    final style = muted
        ? TextStyle(color: context.colors.onSurface.withValues(alpha: 0.4))
        : null;

    return Semantics(
      selected: selected,
      button: option.available,
      child: AppCard(
        selected: selected,
        padding: const EdgeInsets.all(AppSpacing.md),
        onTap: option.available
            ? () => context.read<RideSelectionCubit>().select(category)
            : null,
        child: Row(
          children: [
            Icon(
              category.icon,
              size: 36,
              color: muted ? context.colors.outline : context.colors.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        category.displayName,
                        style: context.textTheme.titleMedium?.merge(style),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.person_rounded,
                        size: 14,
                        color: context.colors.onSurfaceVariant,
                      ),
                      Text(
                        '${category.capacity}',
                        style: context.textTheme.labelSmall,
                      ),
                    ],
                  ),
                  Text(
                    option.available
                        ? '${option.etaMinutes} min away · ${category.tagline}'
                        : 'Not available for this trip',
                    style: context.textTheme.bodySmall?.merge(style),
                  ),
                ],
              ),
            ),
            Text(
              Formatters.currency(option.fare.total),
              style: context.textTheme.titleMedium?.merge(style),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state, required this.onContinue});

  final RideSelectionState state;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final payments = context.watch<PaymentMethodsCubit>().state;
    final method = payments.selected;
    final option = state.selectedOption;

    // A Material (not a decorated Container) so the tile shows its ink.
    return Material(
      color: context.colors.surface,
      shape: Border(top: BorderSide(color: context.colors.outlineVariant)),
      child: SafeArea(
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  method == null
                      ? Icons.payment_rounded
                      : paymentMethodIcon(method.type),
                ),
                title: Text(switch (payments.status) {
                  StateStatus.failure => "Couldn't load payment methods",
                  _ when method == null => 'Loading payment methods…',
                  _ => method.label,
                }),
                subtitle: method == null
                    ? null
                    : Text(
                        paymentMethodSubtitle(method, payments.walletBalance) ??
                            '',
                      ),
                trailing: const Text('Change'),
                onTap: () => payments.status == StateStatus.failure
                    ? context.read<PaymentMethodsCubit>().load()
                    : PaymentMethodPicker.show(context),
              ),
              AppButton(
                label: option == null
                    ? 'No rides available'
                    : 'Choose ${option.category.displayName} · '
                          '${Formatters.currency(option.fare.total)}',
                onPressed: option == null || method == null ? null : onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionsSkeleton extends StatelessWidget {
  const _OptionsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        for (var i = 0; i < 4; i++) ...[
          const AppSkeleton(height: 64, borderRadius: AppRadius.lgAll),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a ride')),
      body: AppEmptyWidget(
        icon: Icons.directions_car_outlined,
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }
}
