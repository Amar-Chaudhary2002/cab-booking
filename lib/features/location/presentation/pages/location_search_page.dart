import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../cubit/current_location_cubit.dart';
import '../cubit/location_search_cubit.dart';
import '../cubit/places_cubit.dart';
import '../cubit/trip_planner_cubit.dart';
import '../widgets/place_tile.dart';

/// What the selected place will be used for.
enum LocationSearchTarget {
  pickup,
  destination,
  home,
  work;

  bool get isTripField => this == pickup || this == destination;

  static LocationSearchTarget parse(String? value) => LocationSearchTarget
      .values
      .firstWhere((t) => t.name == value, orElse: () => destination);
}

class LocationSearchPage extends StatefulWidget {
  const LocationSearchPage({required this.target, super.key});

  final LocationSearchTarget target;

  @override
  State<LocationSearchPage> createState() => _LocationSearchPageState();
}

class _LocationSearchPageState extends State<LocationSearchPage> {
  late LocationSearchTarget _active = widget.target;
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _pickupFocus = FocusNode();
  final _destinationFocus = FocusNode();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _pickupFocus.addListener(
      () => _onFocus(LocationSearchTarget.pickup, _pickupFocus),
    );
    _destinationFocus.addListener(
      () => _onFocus(LocationSearchTarget.destination, _destinationFocus),
    );
    context.read<PlacesCubit>().loadIfNeeded();
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _pickupFocus.dispose();
    _destinationFocus.dispose();
    super.dispose();
  }

  void _onFocus(LocationSearchTarget target, FocusNode node) {
    // Home/Work mode has a single field; only trip planning switches fields.
    if (!widget.target.isTripField) return;
    if (!node.hasFocus || _active == target) return;
    setState(() => _active = target);
    _pickupController.clear();
    _destinationController.clear();
    context.read<LocationSearchCubit>().clear();
  }

  TextEditingController get _activeController =>
      _active == LocationSearchTarget.pickup
      ? _pickupController
      : _destinationController;

  Future<void> _select(Place place) async {
    final trip = context.read<TripPlannerCubit>();
    final currentLocation = context.read<CurrentLocationCubit>().state;

    switch (_active) {
      case LocationSearchTarget.home:
      case LocationSearchTarget.work:
        await _savePlace(place);
      case LocationSearchTarget.pickup:
        if (place.id == trip.state.destination?.id) {
          _showSamePlaceError();
          return;
        }
        trip.setPickup(place);
        if (trip.state.destination == null) {
          _destinationFocus.requestFocus();
        } else {
          context.pop();
        }
      case LocationSearchTarget.destination:
        if (place.id == trip.state.pickup?.id) {
          _showSamePlaceError();
          return;
        }
        trip.setDestination(place);
        if (trip.state.pickup == null && currentLocation.address != null) {
          trip.setPickup(currentLocation.address!, isCurrentLocation: true);
        }
        context.pop();
    }
  }

  Future<void> _savePlace(Place place) async {
    if (_saving) return;
    setState(() => _saving = true);
    final type = _active == LocationSearchTarget.home
        ? SavedPlaceType.home
        : SavedPlaceType.work;
    final failure = await context.read<PlacesCubit>().savePlace(
      type: type,
      place: place,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      context.showAppSnackBar(failure.message, tone: SnackBarTone.error);
      return;
    }
    context
      ..showAppSnackBar(
        '${type == SavedPlaceType.home ? 'Home' : 'Work'} saved',
        tone: SnackBarTone.success,
      )
      ..pop();
  }

  void _showSamePlaceError() => context.showAppSnackBar(
    "Pickup and destination can't be the same place",
    tone: SnackBarTone.error,
  );

  String get _title => switch (widget.target) {
    LocationSearchTarget.home => 'Set Home address',
    LocationSearchTarget.work => 'Set Work address',
    _ => 'Plan your ride',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: Column(
          children: [
            _SearchFields(
              target: widget.target,
              active: _active,
              pickupController: _pickupController,
              destinationController: _destinationController,
              pickupFocus: _pickupFocus,
              destinationFocus: _destinationFocus,
              onChanged: context.read<LocationSearchCubit>().queryChanged,
              onClear: () {
                _activeController.clear();
                context.read<LocationSearchCubit>().clear();
              },
            ),
            if (_saving) const LinearProgressIndicator(minHeight: 2),
            const Divider(),
            Expanded(
              child: BlocBuilder<LocationSearchCubit, LocationSearchState>(
                builder: (context, search) => search.hasQuery
                    ? _Results(state: search, onSelect: _select)
                    : _Suggestions(active: _active, onSelect: _select),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchFields extends StatelessWidget {
  const _SearchFields({
    required this.target,
    required this.active,
    required this.pickupController,
    required this.destinationController,
    required this.pickupFocus,
    required this.destinationFocus,
    required this.onChanged,
    required this.onClear,
  });

  final LocationSearchTarget target;
  final LocationSearchTarget active;
  final TextEditingController pickupController;
  final TextEditingController destinationController;
  final FocusNode pickupFocus;
  final FocusNode destinationFocus;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  Widget _field(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required Color dot,
    required bool autofocus,
    required bool square,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: dot,
            shape: square ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: square ? BorderRadius.circular(2) : null,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                suffixIcon: value.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: onClear,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripPlannerCubit>().state;
    final semantic = context.semanticColors;

    if (!target.isTripField) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.md,
        ),
        child: _field(
          context,
          controller: destinationController,
          focusNode: destinationFocus,
          hint: 'Search for an address',
          dot: context.colors.primary,
          autofocus: true,
          square: false,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          _field(
            context,
            controller: pickupController,
            focusNode: pickupFocus,
            hint: trip.pickup == null
                ? 'Pickup location'
                : trip.pickupIsCurrentLocation
                ? 'Current location · ${trip.pickup!.name}'
                : trip.pickup!.name,
            dot: semantic.success,
            autofocus: target == LocationSearchTarget.pickup,
            square: false,
          ),
          const SizedBox(height: AppSpacing.sm),
          _field(
            context,
            controller: destinationController,
            focusNode: destinationFocus,
            hint: trip.destination?.name ?? 'Where to?',
            dot: context.colors.onSurface,
            autofocus: target == LocationSearchTarget.destination,
            square: true,
          ),
        ],
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.active, required this.onSelect});

  final LocationSearchTarget active;
  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    final places = context.watch<PlacesCubit>().state;
    final location = context.watch<CurrentLocationCubit>().state;
    final position = location.position;

    final children = <Widget>[
      if (active == LocationSearchTarget.pickup && location.address != null)
        PlaceTile(
          icon: Icons.my_location_rounded,
          highlight: true,
          title: 'Use current location',
          subtitle: location.isApproximate
              ? 'Approximate · ${location.address!.name}'
              : location.address!.name,
          onTap: () => onSelect(location.address!),
        ),
      if (active.isTripField && places.saved.isNotEmpty) ...[
        const SectionLabel('Saved'),
        for (final saved in places.saved)
          PlaceTile(
            icon: switch (saved.type) {
              SavedPlaceType.home => Icons.home_rounded,
              SavedPlaceType.work => Icons.work_rounded,
              SavedPlaceType.other => Icons.star_rounded,
            },
            title: saved.label,
            subtitle: saved.place.address,
            distanceKm: position.distanceKmTo(saved.place.location),
            onTap: () => onSelect(saved.place),
          ),
      ],
      if (places.recent.isNotEmpty) ...[
        const SectionLabel('Recent'),
        for (final place in places.recent)
          PlaceTile(
            icon: Icons.history_rounded,
            title: place.name,
            subtitle: place.address,
            distanceKm: position.distanceKmTo(place.location),
            onTap: () => onSelect(place),
          ),
      ],
    ];

    if (places.status == StateStatus.loading && children.isEmpty) {
      return const AppLoading();
    }
    if (places.status == StateStatus.failure && children.isEmpty) {
      return AppErrorWidget(
        compact: true,
        message: places.errorMessage ?? '',
        onRetry: context.read<PlacesCubit>().load,
      );
    }
    if (children.isEmpty) {
      return const AppEmptyWidget(
        compact: true,
        icon: Icons.travel_explore_rounded,
        title: 'Search for a place',
        message: 'Type at least 2 letters of an area, landmark or address.',
      );
    }
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: children,
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state, required this.onSelect});

  final LocationSearchState state;
  final ValueChanged<Place> onSelect;

  @override
  Widget build(BuildContext context) {
    final position = context.select(
      (CurrentLocationCubit cubit) => cubit.state.position,
    );

    switch (state.status) {
      case StateStatus.initial:
      case StateStatus.loading:
        if (state.results.isEmpty) return const AppLoading();
      case StateStatus.failure:
        return AppErrorWidget(
          compact: true,
          message: state.errorMessage ?? '',
          onRetry: context.read<LocationSearchCubit>().retry,
        );
      case StateStatus.empty:
        return AppEmptyWidget(
          compact: true,
          icon: Icons.search_off_rounded,
          title: 'No places found',
          message:
              'Nothing matches "${state.query.trim()}". Try another spelling or a nearby landmark.',
        );
      case StateStatus.success:
        break;
    }

    return Stack(
      children: [
        ListView.builder(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: state.results.length,
          itemBuilder: (context, index) {
            final place = state.results[index];
            return PlaceTile(
              icon: Icons.place_outlined,
              title: place.name,
              subtitle: place.address,
              distanceKm: position.distanceKmTo(place.location),
              onTap: () => onSelect(place),
            );
          },
        ),
        if (state.status == StateStatus.loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}
