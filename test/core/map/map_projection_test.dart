import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/map/map_models.dart';
import 'package:ryvo_passenger/core/map/map_projection.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';

void main() {
  const size = Size(400, 700);

  test('centered camera puts the centre in the middle of the viewport', () {
    const center = GeoPoint(12.97, 77.6);
    final camera = MapProjection.resolve(const CenteredCamera(center), size);

    expect(camera.zoom, 15);
    expect(camera.project(center, size), const Offset(200, 350));
  });

  test('fit camera keeps every point inside the padded viewport', () {
    const points = [
      GeoPoint(12.9756, 77.6051),
      GeoPoint(12.9784, 77.6408),
      GeoPoint(12.9600, 77.6200),
    ];
    final camera = MapProjection.resolve(
      const FitPointsCamera(points, padding: 40),
      size,
    );

    for (final point in points) {
      final p = camera.project(point, size);
      expect(p.dx, inInclusiveRange(39.9, size.width - 39.9));
      expect(p.dy, inInclusiveRange(39.9, size.height - 39.9));
    }
  });

  test('fit camera respects maxZoom for a single point', () {
    final camera = MapProjection.resolve(
      const FitPointsCamera([GeoPoint(12.97, 77.6)], maxZoom: 16),
      size,
    );
    expect(camera.zoom, 16);
  });

  test('north is up', () {
    final camera = MapProjection.resolve(
      const CenteredCamera(GeoPoint(12.97, 77.6)),
      size,
    );
    final north = camera.project(const GeoPoint(12.98, 77.6), size);
    final south = camera.project(const GeoPoint(12.96, 77.6), size);
    expect(north.dy, lessThan(south.dy));
  });
}
