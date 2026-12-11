// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

VehicleModel _$VehicleModelFromJson(Map<String, dynamic> json) => VehicleModel(
  model: json['model'] as String,
  color: json['color'] as String,
  plateNumber: json['plate_number'] as String,
  category: const RideCategoryConverter().fromJson(json['category'] as String),
);

Map<String, dynamic> _$VehicleModelToJson(VehicleModel instance) =>
    <String, dynamic>{
      'model': instance.model,
      'color': instance.color,
      'plate_number': instance.plateNumber,
      'category': const RideCategoryConverter().toJson(instance.category),
    };

DriverModel _$DriverModelFromJson(Map<String, dynamic> json) => DriverModel(
  id: json['id'] as String,
  name: json['name'] as String,
  rating: (json['rating'] as num).toDouble(),
  totalTrips: (json['total_trips'] as num).toInt(),
  phoneNumber: json['phone_number'] as String,
  vehicle: VehicleModel.fromJson(json['vehicle'] as Map<String, dynamic>),
  photoUrl: json['photo_url'] as String?,
);

Map<String, dynamic> _$DriverModelToJson(DriverModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'rating': instance.rating,
      'total_trips': instance.totalTrips,
      'phone_number': instance.phoneNumber,
      'vehicle': instance.vehicle.toJson(),
      'photo_url': ?instance.photoUrl,
    };
