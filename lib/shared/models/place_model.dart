import 'package:json_annotation/json_annotation.dart';

import '../entities/place.dart';
import '../enums/app_enums.dart';
import 'geo_point_model.dart';
import 'json_converters.dart';

part 'place_model.g.dart';

@JsonSerializable()
class PlaceModel {
  const PlaceModel({
    required this.id,
    required this.name,
    required this.address,
    required this.location,
  });

  factory PlaceModel.fromJson(Map<String, dynamic> json) =>
      _$PlaceModelFromJson(json);

  factory PlaceModel.fromEntity(Place place) => PlaceModel(
    id: place.id,
    name: place.name,
    address: place.address,
    location: GeoPointModel.fromEntity(place.location),
  );

  final String id;
  final String name;
  final String address;
  final GeoPointModel location;

  Place toEntity() => Place(
    id: id,
    name: name,
    address: address,
    location: location.toEntity(),
  );

  Map<String, dynamic> toJson() => _$PlaceModelToJson(this);
}

@JsonSerializable()
class SavedPlaceModel {
  const SavedPlaceModel({
    required this.id,
    required this.label,
    required this.type,
    required this.place,
  });

  factory SavedPlaceModel.fromJson(Map<String, dynamic> json) =>
      _$SavedPlaceModelFromJson(json);

  final String id;
  final String label;
  @SavedPlaceTypeConverter()
  final SavedPlaceType type;
  final PlaceModel place;

  SavedPlace toEntity() =>
      SavedPlace(id: id, label: label, type: type, place: place.toEntity());

  Map<String, dynamic> toJson() => _$SavedPlaceModelToJson(this);
}
