import 'package:json_annotation/json_annotation.dart';

import '../entities/geo_point.dart';

part 'geo_point_model.g.dart';

/// `{ "lat": 12.97, "lng": 77.59 }`
@JsonSerializable()
class GeoPointModel {
  const GeoPointModel({required this.lat, required this.lng});

  factory GeoPointModel.fromJson(Map<String, dynamic> json) =>
      _$GeoPointModelFromJson(json);

  factory GeoPointModel.fromEntity(GeoPoint point) =>
      GeoPointModel(lat: point.latitude, lng: point.longitude);

  final double lat;
  final double lng;

  GeoPoint toEntity() => GeoPoint(lat, lng);

  Map<String, dynamic> toJson() => _$GeoPointModelToJson(this);
}
