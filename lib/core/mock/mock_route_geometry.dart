import 'dart:math' as math;

import '../../shared/entities/geo_point.dart';

/// Geometry used by the ride simulation. Routes are synthetic (a stepped
/// path between the two points), not real roads.
abstract final class MockRouteGeometry {
  /// Average city speed used for duration estimates.
  static const double averageSpeedKmh = 22;

  /// A stepped, road-like path from [from] to [to].
  static List<GeoPoint> route(GeoPoint from, GeoPoint to) {
    final midLng = from.longitude + (to.longitude - from.longitude) * 0.55;
    return [
      from,
      GeoPoint(from.latitude, midLng),
      GeoPoint(to.latitude, midLng),
      to,
    ];
  }

  static double lengthKm(List<GeoPoint> path) {
    var total = 0.0;
    for (var i = 1; i < path.length; i++) {
      total += path[i - 1].distanceKmTo(path[i]);
    }
    return total;
  }

  /// Minutes for [km] at city speed, plus pickup/drop-off overhead.
  static int durationMinutes(double km) =>
      math.max(3, (km / averageSpeedKmh * 60).round() + 2);

  /// Position [t] (0..1) of the way along [path], with its heading.
  static ({GeoPoint point, double heading}) along(
    List<GeoPoint> path,
    double t,
  ) {
    final progress = t.clamp(0.0, 1.0);
    if (path.length < 2) return (point: path.first, heading: 0);
    final total = lengthKm(path);
    if (total == 0) return (point: path.first, heading: 0);

    var remaining = total * progress;
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1];
      final b = path[i];
      final segment = a.distanceKmTo(b);
      if (remaining <= segment || i == path.length - 1) {
        final f = segment == 0 ? 1.0 : (remaining / segment).clamp(0.0, 1.0);
        return (point: a.lerpTo(b, f), heading: a.bearingTo(b));
      }
      remaining -= segment;
    }
    return (point: path.last, heading: 0);
  }

  /// A point [km] away from [origin] at [bearingDeg] (small distances).
  static GeoPoint offset(GeoPoint origin, double km, double bearingDeg) {
    final rad = bearingDeg * math.pi / 180;
    final dLat = km * math.cos(rad) / 111.32;
    final dLng =
        km *
        math.sin(rad) /
        (111.32 * math.cos(origin.latitude * math.pi / 180));
    return GeoPoint(origin.latitude + dLat, origin.longitude + dLng);
  }
}
