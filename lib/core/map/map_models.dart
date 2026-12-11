import 'package:equatable/equatable.dart';

import '../../shared/entities/geo_point.dart';

/// Map-SDK-agnostic description of what to draw. Features build these;
/// `AppMapView` renders them with Google Maps or the fallback renderer.
enum MapMarkerKind {
  currentLocation,
  pickup,
  destination,
  driver,
  nearbyDriver,
}

class MapMarker extends Equatable {
  const MapMarker({
    required this.id,
    required this.position,
    required this.kind,
    this.rotation = 0,
    this.label,
  });

  final String id;
  final GeoPoint position;
  final MapMarkerKind kind;

  /// Heading in degrees, used for vehicle markers.
  final double rotation;
  final String? label;

  @override
  List<Object?> get props => [id, position, kind, rotation, label];
}

class MapPolyline extends Equatable {
  const MapPolyline({required this.id, required this.points});

  final String id;
  final List<GeoPoint> points;

  @override
  List<Object?> get props => [id, points];
}

/// Where the camera should look.
sealed class MapCamera extends Equatable {
  const MapCamera();
}

final class CenteredCamera extends MapCamera {
  const CenteredCamera(this.center, {this.zoom = 15});

  final GeoPoint center;
  final double zoom;

  @override
  List<Object?> get props => [center, zoom];
}

/// Frames all [points], leaving [padding] logical pixels around them.
final class FitPointsCamera extends MapCamera {
  const FitPointsCamera(this.points, {this.padding = 64, this.maxZoom = 16});

  final List<GeoPoint> points;
  final double padding;
  final double maxZoom;

  @override
  List<Object?> get props => [points, padding, maxZoom];
}
