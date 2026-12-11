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
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_status.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/ride_category_icon.dart';
import '../../../driver_tracking/presentation/widgets/driver_card.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../payments/presentation/widgets/payment_method_widgets.dart';
import '../bloc/ride_bloc.dart';
import '../cubit/ride_details_cubit.dart';
import '../widgets/ride_widgets.dart';

class RideDetailsPage extends StatefulWidget {
  const RideDetailsPage({super.key});

  @override
  State<RideDetailsPage> createState() => _RideDetailsPageState();
}

class _RideDetailsPageState extends State<RideDetailsPage> {
  int _stars = 0;

  @override
  void initState() {
    super.initState();
    context.read<RideDetailsCubit>().load();
  }

  void _rebook(Ride ride) {
    if (context.read<RideBloc>().state.hasActiveRide) {
      context.showAppSnackBar(
        'Finish your current ride before booking another.',
        tone: SnackBarTone.error,
      );
      return;
    }
    context.read<TripPlannerCubit>()
      ..setPickup(ride.pickup)
      ..setDestination(ride.destination)
      ..preferCategory(ride.category);
    context
      ..goNamed(AppRoutes.home.name)
      ..pushNamed(AppRoutes.rideSelection.name);
  }

  Future<void> _rate() async {
    final failure = await context.read<RideDetailsCubit>().rate(_stars);
    if (!mounted) return;
    context.showAppSnackBar(
      failure?.message ?? 'Thanks for your rating',
      tone: failure == null ? SnackBarTone.success : SnackBarTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RideDetailsCubit>().state;
    return Scaffold(
      appBar: AppBar(title: const Text('Ride details')),
      body: switch (state.status) {
        StateStatus.loading when state.ride == null => const AppLoading(),
        StateStatus.failure => AppErrorWidget(
          message: state.errorMessage ?? '',
          onRetry: context.read<RideDetailsCubit>().load,
        ),
        _ => _content(context, state),
      },
    );
  }

  Widget _content(BuildContext context, RideDetailsState state) {
    final ride = state.ride!;
    final points = [ride.pickup.location, ride.destination.location];
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        SizedBox(
          height: 180,
          child: AppMapView(
            interactive: false,
            camera: FitPointsCamera(points, padding: 40),
            polylines: [MapPolyline(id: 'route', points: points)],
            markers: [
              MapMarker(
                id: 'pickup',
                position: points.first,
                kind: MapMarkerKind.pickup,
              ),
              MapMarker(
                id: 'destination',
                position: points.last,
                kind: MapMarkerKind.destination,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Formatters.fullDateTime(ride.requestedAt),
                      style: context.textTheme.titleSmall,
                    ),
                  ),
                  RideStatusChip(ride.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: RouteSummary(
                  pickup: ride.pickup,
                  destination: ride.destination,
                  pickupTime: ride.startedAt == null
                      ? null
                      : Formatters.time(ride.startedAt!),
                  dropTime: ride.completedAt == null
                      ? null
                      : Formatters.time(ride.completedAt!),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Row(
                  children: [
                    Icon(ride.category.icon, color: context.colors.primary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        '${ride.category.displayName} · '
                        '${Formatters.distance(ride.distanceKm)} · '
                        '${Formatters.duration(ride.durationMinutes)}',
                      ),
                    ),
                  ],
                ),
              ),
              if (ride.driver != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: DriverCard(driver: ride.driver!, showActions: false),
                ),
              ],
              if (ride.isCancelled) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  style: AppCardStyle.filled,
                  child: Text(
                    ride.status == RideStatus.driverNotFound
                        ? 'No driver was available. You were not charged.'
                        : 'Cancelled${ride.cancellationReason == null ? '' : ': ${ride.cancellationReason}'}. '
                              'You were not charged.',
                  ),
                ),
              ],
              if (ride.isCompleted) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Fare', style: context.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.sm),
                      FareBreakdownView(fare: ride.fare, totalLabel: 'Paid'),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Icon(paymentMethodIcon(ride.paymentMethod), size: 18),
                          const SizedBox(width: AppSpacing.sm),
                          Text(ride.paymentMethod.displayName),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    children: [
                      Text(
                        ride.rating == null ? 'Rate this ride' : 'Your rating',
                        style: context.textTheme.titleSmall,
                      ),
                      StarRatingInput(
                        value: ride.rating ?? _stars,
                        size: 32,
                        onChanged: ride.rating == null && !state.isRating
                            ? (v) => setState(() => _stars = v)
                            : null,
                      ),
                      if (ride.rating == null && _stars > 0)
                        AppButton(
                          label: 'Submit rating',
                          variant: AppButtonVariant.secondary,
                          isLoading: state.isRating,
                          onPressed: _rate,
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Book this ride again',
                icon: Icons.replay_rounded,
                onPressed: () => _rebook(ride),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
