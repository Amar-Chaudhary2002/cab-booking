import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import 'fallback_map_view.dart';
import 'google_map_view.dart';
import 'map_models.dart';

/// The only map widget features use.
///
/// Renders Google Maps when `MAPS_ENABLED=true` on a platform the plugin
/// supports (Android, iOS, web); otherwise the built-in [FallbackMapView].
/// Features describe *what* to show with [MapMarker]/[MapPolyline]/[MapCamera]
/// and never touch a map SDK directly.
class AppMapView extends StatelessWidget {
  const AppMapView({
    required this.camera,
    super.key,
    this.markers = const [],
    this.polylines = const [],
    this.interactive = true,
  });

  final MapCamera camera;
  final List<MapMarker> markers;
  final List<MapPolyline> polylines;
  final bool interactive;

  static bool get _platformSupportsGoogleMaps =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context) {
    final useGoogle =
        context.read<AppConfig>().mapsEnabled && _platformSupportsGoogleMaps;

    return useGoogle
        ? GoogleMapView(
            camera: camera,
            markers: markers,
            polylines: polylines,
            interactive: interactive,
          )
        : FallbackMapView(
            camera: camera,
            markers: markers,
            polylines: polylines,
            interactive: interactive,
          );
  }
}
