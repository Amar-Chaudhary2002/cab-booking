// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavePlaceRequest _$SavePlaceRequestFromJson(Map<String, dynamic> json) =>
    SavePlaceRequest(
      label: json['label'] as String,
      type: const SavedPlaceTypeConverter().fromJson(json['type'] as String),
      place: PlaceModel.fromJson(json['place'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$SavePlaceRequestToJson(SavePlaceRequest instance) =>
    <String, dynamic>{
      'label': instance.label,
      'type': const SavedPlaceTypeConverter().toJson(instance.type),
      'place': instance.place.toJson(),
    };
