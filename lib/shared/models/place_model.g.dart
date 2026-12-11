// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'place_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PlaceModel _$PlaceModelFromJson(Map<String, dynamic> json) => PlaceModel(
  id: json['id'] as String,
  name: json['name'] as String,
  address: json['address'] as String,
  location: GeoPointModel.fromJson(json['location'] as Map<String, dynamic>),
);

Map<String, dynamic> _$PlaceModelToJson(PlaceModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'address': instance.address,
      'location': instance.location.toJson(),
    };

SavedPlaceModel _$SavedPlaceModelFromJson(Map<String, dynamic> json) =>
    SavedPlaceModel(
      id: json['id'] as String,
      label: json['label'] as String,
      type: const SavedPlaceTypeConverter().fromJson(json['type'] as String),
      place: PlaceModel.fromJson(json['place'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SavedPlaceModelToJson(SavedPlaceModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'type': const SavedPlaceTypeConverter().toJson(instance.type),
      'place': instance.place.toJson(),
    };
