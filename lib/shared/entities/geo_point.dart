import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// A WGS84 coordinate. Pure Dart so the domain layer can reason about
/// distances without depending on any map SDK.
class GeoPoint extends Equatable {
  const GeoPoint(this.latitude, this.longitude)
    : assert(latitude >= -90 && latitude <= 90),
      assert(longitude >= -180 && longitude <= 180);

  final double latitude;
  final double longitude;

  static const double _earthRadiusKm = 6371.0088;

  /// Great-circle distance in kilometres (haversine).
  double distanceKmTo(GeoPoint other) {
    final dLat = _rad(other.latitude - latitude);
    final dLng = _rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(latitude)) *
            math.cos(_rad(other.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(a)));
  }

  /// Initial bearing towards [other] in degrees (0 = north, clockwise).
  double bearingTo(GeoPoint other) {
    final lat1 = _rad(latitude);
    final lat2 = _rad(other.latitude);
    final dLng = _rad(other.longitude - longitude);
    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  /// Linear interpolation; accurate enough for city-scale segments.
  GeoPoint lerpTo(GeoPoint other, double t) => GeoPoint(
    latitude + (other.latitude - latitude) * t,
    longitude + (other.longitude - longitude) * t,
  );

  static double _rad(double deg) => deg * math.pi / 180;
  static double _deg(double rad) => rad * 180 / math.pi;

  @override
  List<Object?> get props => [latitude, longitude];

  @override
  String toString() =>
      'GeoPoint(${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)})';
}
