import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/ride_category_icon.dart';
import '../../../location/presentation/cubit/current_location_cubit.dart';
import '../../../location/presentation/cubit/places_cubit.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../location/presentation/widgets/place_tile.dart';
import '../../../ride_booking/presentation/widgets/ride_widgets.dart';

/// "Where to?" entry point.
class WhereToBar extends StatelessWidget {
  const WhereToBar({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Semantics(
      button: true,
      label: 'Where are you going?',
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: scheme.onSurface),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Where are you going?',
                    style: context.textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 16),
                      const SizedBox(width: AppSpacing.xs),
                      Text('Now', style: context.textTheme.labelMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Confirmed pickup → destination with edit, swap and clear actions.
class TripSummaryCard extends StatelessWidget {
  const TripSummaryCard({
    required this.trip,
    required this.onEditPickup,
    required this.onEditDestination,
    required this.onChooseRide,
    super.key,
  });

  final TripPlannerState trip;
  final VoidCallback onEditPickup;
  final VoidCallback onEditDestination;
  final VoidCallback onChooseRide;

  @override
  Widget build(BuildContext context) {
    final planner = context.read<TripPlannerCubit>();
    final semantic = context.semanticColors;
    final distance = trip.straightLineKm;

    Widget row({
      required Widget marker,
      required String label,
      required String title,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              marker,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.textTheme.labelSmall),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    row(
                      marker: Icon(
                        Icons.circle,
                        size: 12,
                        color: semantic.success,
                      ),
                      label: trip.pickupIsCurrentLocation
                          ? 'PICKUP · CURRENT LOCATION'
                          : 'PICKUP',
                      title: trip.pickup?.name ?? 'Set pickup',
                      onTap: onEditPickup,
                    ),
                    row(
                      marker: Icon(
                        Icons.square_rounded,
                        size: 12,
                        color: context.colors.onSurface,
                      ),
                      label: 'DROP-OFF',
                      title: trip.destination?.name ?? 'Set destination',
                      onTap: onEditDestination,
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    tooltip: 'Swap pickup and drop-off',
                    onPressed: planner.swap,
                    icon: const Icon(Icons.swap_vert_rounded),
                  ),
                  IconButton(
                    tooltip: 'Clear destination',
                    onPressed: planner.clearDestination,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ],
          ),
          if (distance != null) ...[
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  Icons.straighten_rounded,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${Formatters.distance(distance)} away in a straight line'
                    '${trip.preferredCategory == null ? '' : ' · ${trip.preferredCategory!.displayName} preferred'}',
                    style: context.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (trip.isReady) ...[
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: AppButton(
                label: 'Choose a ride',
                icon: Icons.arrow_forward_rounded,
                onPressed: onChooseRide,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The ride in progress, shown instead of trip planning.
class ActiveRideBanner extends StatelessWidget {
  const ActiveRideBanner({required this.ride, required this.onTap, super.key});

  final Ride ride;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      style: AppCardStyle.filled,
      onTap: onTap,
      child: Row(
        children: [
          Icon(ride.category.icon, size: 32, color: context.colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ride.status.label, style: context.textTheme.titleMedium),
                Text(
                  'To ${ride.destination.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Text('View'),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

/// Prompt shown when the device location could not be used.
class LocationAttentionBanner extends StatelessWidget {
  const LocationAttentionBanner({required this.state, super.key});

  final CurrentLocationState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CurrentLocationCubit>();
    final canOpenSettings =
        state.status == CurrentLocationStatus.permissionPermanentlyDenied ||
        state.status == CurrentLocationStatus.serviceDisabled;

    return AppCard(
      style: AppCardStyle.filled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_off_rounded,
                color: context.semanticColors.warning,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  '${state.message ?? 'Location unavailable.'} '
                  'Showing an approximate pickup for now.',
                  style: context.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (canOpenSettings) ...[
                Expanded(
                  child: AppButton(
                    label: 'Open settings',
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: cubit.openSettings,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: AppButton(
                  label: canOpenSettings ? 'Try again' : 'Allow location',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.outline,
                  isLoading: state.isLocating,
                  onPressed: cubit.locate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Home / Work shortcuts; empty slots invite the user to add them.
class SavedPlaceShortcuts extends StatelessWidget {
  const SavedPlaceShortcuts({
    required this.places,
    required this.onSelect,
    required this.onAdd,
    super.key,
  });

  final PlacesState places;
  final ValueChanged<Place> onSelect;
  final ValueChanged<bool> onAdd;

  @override
  Widget build(BuildContext context) {
    Widget chip({
      required IconData icon,
      required String label,
      required String? subtitle,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.textTheme.titleSmall),
                    Text(
                      subtitle ?? 'Add address',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final home = places.home;
    final work = places.work;
    return Row(
      children: [
        chip(
          icon: Icons.home_rounded,
          label: 'Home',
          subtitle: home?.place.name,
          onTap: home == null ? () => onAdd(true) : () => onSelect(home.place),
        ),
        const SizedBox(width: AppSpacing.md),
        chip(
          icon: Icons.work_rounded,
          label: 'Work',
          subtitle: work?.place.name,
          onTap: work == null ? () => onAdd(false) : () => onSelect(work.place),
        ),
      ],
    );
  }
}

class RideCategoryShortcuts extends StatelessWidget {
  const RideCategoryShortcuts({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final RideCategory? selected;
  final ValueChanged<RideCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: AppSpacing.pagePadding,
        itemCount: RideCategory.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final category = RideCategory.values[index];
          return SizedBox(
            width: 92,
            child: AppCard(
              selected: category == selected,
              padding: const EdgeInsets.all(AppSpacing.sm),
              onTap: () => onSelect(category),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(category.icon, size: 28, color: context.colors.primary),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    category.displayName,
                    style: context.textTheme.titleSmall,
                  ),
                  Text(
                    '${category.capacity} seat${category.capacity > 1 ? 's' : ''}',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class RecentDestinations extends StatelessWidget {
  const RecentDestinations({required this.onSelect, super.key});

  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    final places = context.watch<PlacesCubit>().state;
    final position = context.select(
      (CurrentLocationCubit c) => c.state.position,
    );

    return switch (places.status) {
      StateStatus.initial || StateStatus.loading => const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.md,
        ),
        child: Column(
          children: [
            AppSkeleton(height: 44),
            SizedBox(height: AppSpacing.md),
            AppSkeleton(height: 44),
          ],
        ),
      ),
      StateStatus.failure => AppErrorWidget(
        compact: true,
        title: "Couldn't load your places",
        message: places.errorMessage ?? '',
        onRetry: context.read<PlacesCubit>().load,
      ),
      StateStatus.success when places.recent.isEmpty => const Padding(
        padding: EdgeInsets.all(AppSpacing.page),
        child: AppEmptyWidget(
          compact: true,
          icon: Icons.history_rounded,
          title: 'No recent trips',
          message: 'Places you ride to will show up here.',
        ),
      ),
      StateStatus.success || StateStatus.empty => Column(
        children: [
          for (final place in places.recent)
            PlaceTile(
              icon: Icons.history_rounded,
              title: place.name,
              subtitle: place.address,
              distanceKm: position.distanceKmTo(place.location),
              onTap: () => onSelect(place),
            ),
        ],
      ),
    };
  }
}
