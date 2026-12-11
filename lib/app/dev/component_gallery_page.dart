import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/extensions/context_extensions.dart';
import '../../core/map/app_map_view.dart';
import '../../core/map/map_models.dart';
import '../../features/settings/domain/entities/theme_preference.dart';
import '../../features/settings/presentation/cubit/theme_cubit.dart';
import '../../shared/entities/geo_point.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/app_state_views.dart';
import '../../shared/widgets/app_text_field.dart';
import '../theme/app_dimensions.dart';

/// Developer-only showcase of the design system and foundation services.
/// Registered in debug builds; replaced as the start route in Phase 2.
class ComponentGalleryPage extends StatelessWidget {
  const ComponentGalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final config = context.read<AppConfig>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ryvo design system')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.huge,
              ),
              children: [
                const Center(child: AppLogo(size: 56, showWordmark: true)),
                const SizedBox(height: AppSpacing.xxl),
                const _Section('Appearance', child: _ThemeSelector()),
                _Section('Configuration', child: _ConfigCard(config: config)),
                const _Section('Buttons', child: _ButtonsDemo()),
                const _Section('Inputs', child: _InputsDemo()),
                const _Section('Cards', child: _CardsDemo()),
                const _Section('States', child: _StatesDemo()),
                const _Section('Map', child: _MapDemo()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        return SegmentedButton<ThemePreference>(
          segments: const [
            ButtonSegment(
              value: ThemePreference.system,
              label: Text('System'),
              icon: Icon(Icons.brightness_auto_outlined),
            ),
            ButtonSegment(
              value: ThemePreference.light,
              label: Text('Light'),
              icon: Icon(Icons.light_mode_outlined),
            ),
            ButtonSegment(
              value: ThemePreference.dark,
              label: Text('Dark'),
              icon: Icon(Icons.dark_mode_outlined),
            ),
          ],
          selected: {state.preference},
          onSelectionChanged: (selection) =>
              context.read<ThemeCubit>().setPreference(selection.first),
        );
      },
    );
  }
}

class _ConfigCard extends StatelessWidget {
  const _ConfigCard({required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.textTheme.bodyMedium)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: context.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );

    return AppCard(
      style: AppCardStyle.filled,
      child: Column(
        children: [
          row('Base URL', config.apiBaseUrl),
          row(
            'Maps',
            config.mapsEnabled ? 'Google Maps' : 'Simulated fallback',
          ),
        ],
      ),
    );
  }
}

class _ButtonsDemo extends StatefulWidget {
  const _ButtonsDemo();

  @override
  State<_ButtonsDemo> createState() => _ButtonsDemoState();
}

class _ButtonsDemoState extends State<_ButtonsDemo> {
  bool _loading = false;

  Future<void> _simulate() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _loading = false);
    context.showAppSnackBar('Done!', tone: SnackBarTone.success);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppButton(
          label: 'Primary · tap to load',
          isLoading: _loading,
          onPressed: _simulate,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Secondary',
          variant: AppButtonVariant.secondary,
          icon: Icons.local_offer_outlined,
          onPressed: () => context.showAppSnackBar('Secondary tapped'),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Outline',
          variant: AppButtonVariant.outline,
          onPressed: () => context.showAppSnackBar('Outline tapped'),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Danger',
                variant: AppButtonVariant.danger,
                size: AppButtonSize.small,
                onPressed: () => context.showAppSnackBar(
                  'Something failed',
                  tone: SnackBarTone.error,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: AppButton(
                label: 'Disabled',
                size: AppButtonSize.small,
                onPressed: null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InputsDemo extends StatelessWidget {
  const _InputsDemo();

  @override
  Widget build(BuildContext context) {
    return Form(
      child: Column(
        children: [
          AppTextField(
            label: 'Email',
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            validator: (value) => value != null && value.contains('@')
                ? null
                : 'Enter a valid email address',
          ),
          const SizedBox(height: AppSpacing.md),
          const AppTextField(
            hint: 'Where are you going?',
            prefixIcon: Icons.search_rounded,
          ),
        ],
      ),
    );
  }
}

class _CardsDemo extends StatefulWidget {
  const _CardsDemo();

  @override
  State<_CardsDemo> createState() => _CardsDemoState();
}

class _CardsDemoState extends State<_CardsDemo> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    Widget option(int index, String title, String price) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        selected: _selected == index,
        onTap: () => setState(() => _selected = index),
        child: Row(
          children: [
            Expanded(child: Text(title, style: context.textTheme.titleMedium)),
            Text(price, style: context.textTheme.titleMedium),
          ],
        ),
      ),
    );

    return Column(
      children: [
        option(0, 'Selectable card', '₹149'),
        option(1, 'Tap to select', '₹212'),
        AppCard(
          style: AppCardStyle.elevated,
          child: Row(
            children: [
              const AppAvatar(name: 'Ravi Kumar'),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Elevated card for map overlays',
                  style: context.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Open bottom sheet',
          variant: AppButtonVariant.outline,
          onPressed: () => AppBottomSheet.show<void>(
            context: context,
            title: 'Bottom sheet',
            builder: (sheetContext) => Padding(
              padding: AppSpacing.pagePadding,
              child: AppButton(
                label: 'Close',
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatesDemo extends StatelessWidget {
  const _StatesDemo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppCard(
          child: SizedBox(
            height: 120,
            child: AppLoading(message: 'Loading rides…'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: AppErrorWidget(
            compact: true,
            message: 'No internet connection. Please check your network and try again.',
            onRetry: () => context.showAppSnackBar('Retrying…'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppCard(
          child: AppEmptyWidget(
            compact: true,
            icon: Icons.receipt_long_outlined,
            title: 'No rides yet',
            message: 'Your completed trips will show up here.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppCard(
          child: Column(
            children: [
              AppSkeleton(height: 18),
              SizedBox(height: AppSpacing.sm),
              AppSkeleton(height: 14, width: 180),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapDemo extends StatefulWidget {
  const _MapDemo();

  @override
  State<_MapDemo> createState() => _MapDemoState();
}

class _MapDemoState extends State<_MapDemo> {
  // Sample coordinates (Bengaluru) used for demonstration only.
  static const _route = [
    GeoPoint(12.97560, 77.60510),
    GeoPoint(12.97420, 77.61220),
    GeoPoint(12.97300, 77.61980),
    GeoPoint(12.97530, 77.62650),
    GeoPoint(12.97710, 77.63380),
    GeoPoint(12.97840, 77.64080),
  ];

  int _driverIndex = 0;

  void _advance() =>
      setState(() => _driverIndex = (_driverIndex + 1) % _route.length);

  @override
  Widget build(BuildContext context) {
    final driver = _route[_driverIndex];
    final next = _route[(_driverIndex + 1) % _route.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.lgAll,
          child: SizedBox(
            height: 280,
            child: AppMapView(
              camera: const FitPointsCamera(_route),
              polylines: const [MapPolyline(id: 'route', points: _route)],
              markers: [
                MapMarker(
                  id: 'pickup',
                  position: _route.first,
                  kind: MapMarkerKind.pickup,
                  label: 'MG Road',
                ),
                MapMarker(
                  id: 'destination',
                  position: _route.last,
                  kind: MapMarkerKind.destination,
                  label: 'Indiranagar',
                ),
                MapMarker(
                  id: 'driver',
                  position: driver,
                  kind: MapMarkerKind.driver,
                  rotation: driver.bearingTo(next),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Move simulated driver',
          variant: AppButtonVariant.outline,
          icon: Icons.navigation_outlined,
          onPressed: _advance,
        ),
      ],
    );
  }
}
