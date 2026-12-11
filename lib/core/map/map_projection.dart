import 'dart:math' as math;
import 'dart:ui';

import '../../shared/entities/geo_point.dart';
import 'map_models.dart';

/// Web Mercator maths shared by the fallback renderer and its tests.
abstract final class MapProjection {
  static const double tileSize = 256;
  static const double minZoom = 3;
  static const double maxZoom = 19;

  /// World-pixel coordinate at zoom 0 (range 0..256).
  static Offset toWorld(GeoPoint point) {
    final x = (point.longitude + 180) / 360 * tileSize;
    final latRad = point.latitude * math.pi / 180;
    final y =
        (1 - math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi) /
        2 *
        tileSize;
    return Offset(x, y);
  }

  static double scaleFor(double zoom) => math.pow(2, zoom).toDouble();

  /// Converts a camera description into a concrete centre/zoom for a
  /// viewport of [size].
  static ResolvedCamera resolve(MapCamera camera, Size size) {
    switch (camera) {
      case CenteredCamera(:final center, :final zoom):
        return ResolvedCamera(toWorld(center), zoom.clamp(minZoom, maxZoom));
      case FitPointsCamera(:final points, :final padding, maxZoom: final cap):
        if (points.isEmpty) {
          return const ResolvedCamera(Offset(128, 128), minZoom);
        }
        final world = points.map(toWorld).toList();
        var minX = world.first.dx, maxX = world.first.dx;
        var minY = world.first.dy, maxY = world.first.dy;
        for (final p in world.skip(1)) {
          minX = math.min(minX, p.dx);
          maxX = math.max(maxX, p.dx);
          minY = math.min(minY, p.dy);
          maxY = math.max(maxY, p.dy);
        }
        final center = Offset((minX + maxX) / 2, (minY + maxY) / 2);
        final spanX = math.max(maxX - minX, 1e-9);
        final spanY = math.max(maxY - minY, 1e-9);
        final availableW = math.max(size.width - padding * 2, 32);
        final availableH = math.max(size.height - padding * 2, 32);
        final scale = math.min(availableW / spanX, availableH / spanY);
        final zoom = (math.log(scale) / math.ln2).clamp(minZoom, cap);
        return ResolvedCamera(center, zoom.toDouble());
    }
  }
}

/// Camera with a concrete centre (world pixels at zoom 0) and zoom.
class ResolvedCamera {
  const ResolvedCamera(this.centerWorld, this.zoom);

  final Offset centerWorld;
  final double zoom;

  double get scale => MapProjection.scaleFor(zoom);

  /// Screen position of [point] inside a viewport of [size].
  Offset project(GeoPoint point, Size size) =>
      projectWorld(MapProjection.toWorld(point), size);

  Offset projectWorld(Offset world, Size size) =>
      (world - centerWorld) * scale + size.center(Offset.zero);

  ResolvedCamera lerpTo(ResolvedCamera other, double t) => ResolvedCamera(
    Offset.lerp(centerWorld, other.centerWorld, t)!,
    lerpDouble(zoom, other.zoom, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is ResolvedCamera &&
      other.centerWorld == centerWorld &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(centerWorld, zoom);
}
