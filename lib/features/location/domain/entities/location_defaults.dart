import '../../../../shared/entities/geo_point.dart';

abstract final class LocationDefaults {
  /// Used when the device location is unavailable (permission denied,
  /// services off, no fix). Central Bengaluru, matching the sample data.
  static const GeoPoint fallbackCenter = GeoPoint(12.9716, 77.5946);
}
