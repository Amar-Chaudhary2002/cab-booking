import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/map/app_map_view.dart';
import '../../../../core/map/map_models.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/ride_category.dart';
import '../../../../shared/widgets/app_avatar.dart';
import '../../../authentication/presentation/cubit/auth_session_cubit.dart';
import '../../../location/presentation/cubit/current_location_cubit.dart';
import '../../../location/presentation/cubit/places_cubit.dart';
import '../../../location/presentation/cubit/trip_planner_cubit.dart';
import '../../../location/presentation/pages/location_search_page.dart';
import '../../../location/presentation/widgets/place_tile.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../ride_booking/presentation/bloc/ride_bloc.dart';
import '../widgets/home_sheet_sections.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double _sheetMin = 0.34;
  static const double _sheetInitial = 0.5;

  @override
  void initState() {
    super.initState();
    final location = context.read<CurrentLocationCubit>();
    if (location.state.status == CurrentLocationStatus.initial) {
      location.locate();
    } else if (location.state.address != null) {
      context.read<TripPlannerCubit>().currentLocationResolved(
        location.state.address!,
      );
    }
    context.read<PlacesCubit>().loadIfNeeded();
    context.read<NotificationsCubit>().loadIfNeeded();
    // A ride may still be in progress from before an app restart.
    context.read<RideBloc>().add(const RideResumeRequested());
  }

  void _search(LocationSearchTarget target) => context.pushNamed(
    AppRoutes.locationSearch.name,
    queryParameters: {'target': target.name},
  );

  void _goTo(Place destination) {
    final trip = context.read<TripPlannerCubit>();
    if (destination.id == trip.state.pickup?.id) {
      context.showAppSnackBar(
        "You're already here. Choose a different destination.",
      );
      return;
    }
    trip.setDestination(destination);
  }

  void _onCategory(RideCategory category) {
    final trip = context.read<TripPlannerCubit>();
    trip.preferCategory(
      trip.state.preferredCategory == category ? null : category,
    );
    if (trip.state.destination == null &&
        trip.state.preferredCategory != null) {
      _search(LocationSearchTarget.destination);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CurrentLocationCubit, CurrentLocationState>(
          listenWhen: (p, c) => p.address != c.address && c.address != null,
          listener: (context, state) => context
              .read<TripPlannerCubit>()
              .currentLocationResolved(state.address!),
        ),
      ],
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  bottom: height * (_sheetMin - 0.04),
                  child: const _HomeMap(),
                ),
                const _TopBar(),
                Positioned(
                  right: AppSpacing.lg,
                  bottom: height * _sheetInitial + AppSpacing.md,
                  child: const _RecenterButton(),
                ),
                DraggableScrollableSheet(
                  minChildSize: _sheetMin,
                  maxChildSize: 0.92,
                  snap: true,
                  snapSizes: const [_sheetInitial],
                  builder: (context, scrollController) => _HomeSheet(
                    scrollController: scrollController,
                    onSearch: _search,
                    onSelectPlace: _goTo,
                    onCategory: _onCategory,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HomeMap extends StatelessWidget {
  const _HomeMap();

  @override
  Widget build(BuildContext context) {
    final location = context.watch<CurrentLocationCubit>().state;
    final trip = context.watch<TripPlannerCubit>().state;

    final markers = <MapMarker>[
      if (!location.isApproximate)
        MapMarker(
          id: 'me',
          position: location.position,
          kind: MapMarkerKind.currentLocation,
        ),
      if (trip.pickup != null &&
          (trip.destination != null || location.isApproximate))
        MapMarker(
          id: 'pickup',
          position: trip.pickup!.location,
          kind: MapMarkerKind.pickup,
          label: trip.destination != null ? trip.pickup!.name : null,
        ),
      if (trip.destination != null)
        MapMarker(
          id: 'destination',
          position: trip.destination!.location,
          kind: MapMarkerKind.destination,
          label: trip.destination!.name,
        ),
    ];

    final MapCamera camera = trip.isReady
        ? FitPointsCamera([
            trip.pickup!.location,
            trip.destination!.location,
          ], padding: 72)
        : CenteredCamera(trip.pickup?.location ?? location.position);

    return AppMapView(camera: camera, markers: markers);
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthSessionCubit c) => c.state.user);
    final unread = context.select(
      (NotificationsCubit c) => c.state.unreadCount,
    );

    Widget circle({
      required Widget child,
      required String tooltip,
      required VoidCallback onTap,
    }) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: context.colors.surface,
          shape: const CircleBorder(),
          elevation: 3,
          shadowColor: context.semanticColors.shadow,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(dimension: 48, child: Center(child: child)),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            circle(
              tooltip: 'Account',
              onTap: () => context.goNamed(AppRoutes.account.name),
              child: AppAvatar(name: user?.fullName ?? 'You', size: 40),
            ),
            const Spacer(),
            circle(
              tooltip: unread > 0
                  ? 'Notifications, $unread unread'
                  : 'Notifications',
              onTap: () => context.pushNamed(AppRoutes.notifications.name),
              child: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecenterButton extends StatelessWidget {
  const _RecenterButton();

  @override
  Widget build(BuildContext context) {
    final locating = context.select(
      (CurrentLocationCubit c) => c.state.isLocating,
    );
    return FloatingActionButton.small(
      heroTag: 'recenter',
      tooltip: 'Use my location',
      backgroundColor: context.colors.surface,
      foregroundColor: context.colors.onSurface,
      onPressed: locating
          ? null
          : () {
              context.read<TripPlannerCubit>().setPickup(
                context.read<CurrentLocationCubit>().state.address ??
                    context.read<TripPlannerCubit>().state.pickup!,
                isCurrentLocation: true,
              );
              context.read<CurrentLocationCubit>().locate();
            },
      child: locating
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.my_location_rounded),
    );
  }
}

class _HomeSheet extends StatelessWidget {
  const _HomeSheet({
    required this.scrollController,
    required this.onSearch,
    required this.onSelectPlace,
    required this.onCategory,
  });

  final ScrollController scrollController;
  final ValueChanged<LocationSearchTarget> onSearch;
  final ValueChanged<Place> onSelectPlace;
  final ValueChanged<RideCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthSessionCubit c) => c.state.user);
    final trip = context.watch<TripPlannerCubit>().state;
    final location = context.watch<CurrentLocationCubit>().state;
    final places = context.watch<PlacesCubit>().state;
    final ride = context.watch<RideBloc>().state;
    final activeRide = ride.hasActiveRide ? ride.ride : null;

    // A Material (not a DecoratedBox) so list tiles show their ink.
    return Material(
      color: context.colors.surface,
      borderRadius: AppRadius.xlTop,
      elevation: 8,
      shadowColor: context.semanticColors.shadow,
      clipBehavior: Clip.antiAlias,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: AppSpacing.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${Formatters.greeting(DateTime.now())}'
                  '${user == null ? '' : ', ${user.firstName}'}',
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (activeRide != null)
                  ActiveRideBanner(
                    ride: activeRide,
                    onTap: () => context.pushNamed(
                      AppRoutes.rideTracking.name,
                      pathParameters: {'rideId': activeRide.id},
                    ),
                  )
                else if (trip.destination == null)
                  WhereToBar(
                    onTap: () => onSearch(LocationSearchTarget.destination),
                  )
                else
                  TripSummaryCard(
                    trip: trip,
                    onEditPickup: () => onSearch(LocationSearchTarget.pickup),
                    onEditDestination: () =>
                        onSearch(LocationSearchTarget.destination),
                    onChooseRide: () =>
                        context.pushNamed(AppRoutes.rideSelection.name),
                  ),
                if (location.needsAttention) ...[
                  const SizedBox(height: AppSpacing.md),
                  LocationAttentionBanner(state: location),
                ],
                const SizedBox(height: AppSpacing.lg),
                SavedPlaceShortcuts(
                  places: places,
                  onSelect: onSelectPlace,
                  onAdd: (isHome) => onSearch(
                    isHome
                        ? LocationSearchTarget.home
                        : LocationSearchTarget.work,
                  ),
                ),
              ],
            ),
          ),
          const SectionLabel('Choose a ride'),
          RideCategoryShortcuts(
            selected: trip.preferredCategory,
            onSelect: onCategory,
          ),
          const SectionLabel('Recent destinations'),
          RecentDestinations(onSelect: onSelectPlace),
        ],
      ),
    );
  }
}
