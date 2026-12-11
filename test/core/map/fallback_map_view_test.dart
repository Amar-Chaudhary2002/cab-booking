import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/core/map/app_map_view.dart';
import 'package:ryvo_passenger/core/map/fallback_map_view.dart';
import 'package:ryvo_passenger/core/map/google_map_view.dart';
import 'package:ryvo_passenger/core/map/map_models.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';

import '../../helpers/test_app.dart';

void main() {
  const pickup = GeoPoint(12.9756, 77.6051);
  const destination = GeoPoint(12.9784, 77.6408);

  Widget map({GeoPoint driver = pickup}) => SizedBox(
    width: 400,
    height: 600,
    child: AppMapView(
      camera: const FitPointsCamera([pickup, destination]),
      polylines: const [
        MapPolyline(id: 'route', points: [pickup, destination]),
      ],
      markers: [
        const MapMarker(
          id: 'pickup',
          position: pickup,
          kind: MapMarkerKind.pickup,
          label: 'MG Road',
        ),
        const MapMarker(
          id: 'destination',
          position: destination,
          kind: MapMarkerKind.destination,
        ),
        MapMarker(id: 'driver', position: driver, kind: MapMarkerKind.driver),
      ],
    ),
  );

  testWidgets('uses the fallback renderer when maps are not configured', (
    tester,
  ) async {
    await tester.pumpThemed(map());

    expect(find.byType(FallbackMapView), findsOneWidget);
    expect(find.byType(GoogleMapView), findsNothing);
    expect(find.byType(MapMarkerIcon), findsNWidgets(3));
    expect(find.text('MG Road'), findsOneWidget);
    expect(find.text('Simulated map'), findsOneWidget);
  });

  testWidgets('markers are placed inside the viewport', (tester) async {
    await tester.pumpThemed(map());
    final viewport = tester.getRect(find.byType(FallbackMapView));

    for (final icon in tester.widgetList<MapMarkerIcon>(
      find.byType(MapMarkerIcon),
    )) {
      final center = tester.getCenter(find.byWidget(icon));
      expect(viewport.contains(center), isTrue, reason: icon.marker.id);
    }
  });

  testWidgets('driver marker animates towards its new position', (
    tester,
  ) async {
    await tester.pumpThemed(map());
    final driverFinder = find.byWidgetPredicate(
      (w) => w is MapMarkerIcon && w.marker.id == 'driver',
    );
    final start = tester.getCenter(driverFinder);

    await tester.pumpThemed(map(driver: destination));
    await tester.pump(const Duration(milliseconds: 900));
    final midway = tester.getCenter(driverFinder);
    await tester.pumpAndSettle();
    final end = tester.getCenter(driverFinder);

    expect(midway.dx, greaterThan(start.dx));
    expect(end.dx, greaterThan(midway.dx));
  });

  testWidgets('supports dragging without errors', (tester) async {
    await tester.pumpThemed(map());
    await tester.drag(find.byType(FallbackMapView), const Offset(-80, 40));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in dark mode', (tester) async {
    await tester.pumpThemed(map(), themeMode: ThemeMode.dark);
    expect(find.byType(FallbackMapView), findsOneWidget);
  });
}
