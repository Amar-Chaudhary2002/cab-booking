import 'package:json_annotation/json_annotation.dart';

import '../entities/driver.dart';
import '../enums/ride_category.dart';
import 'json_converters.dart';

part 'driver_model.g.dart';

@JsonSerializable()
class VehicleModel {
  const VehicleModel({
    required this.model,
    required this.color,
    required this.plateNumber,
    required this.category,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleModelFromJson(json);

  final String model;
  final String color;
  final String plateNumber;
  @RideCategoryConverter()
  final RideCategory category;

  Vehicle toEntity() => Vehicle(
    model: model,
    color: color,
    plateNumber: plateNumber,
    category: category,
  );

  Map<String, dynamic> toJson() => _$VehicleModelToJson(this);
}

@JsonSerializable()
class DriverModel {
  const DriverModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.totalTrips,
    required this.phoneNumber,
    required this.vehicle,
    this.photoUrl,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) =>
      _$DriverModelFromJson(json);

  final String id;
  final String name;
  final double rating;
  final int totalTrips;
  final String phoneNumber;
  final VehicleModel vehicle;
  final String? photoUrl;

  Driver toEntity() => Driver(
    id: id,
    name: name,
    rating: rating,
    totalTrips: totalTrips,
    phoneNumber: phoneNumber,
    vehicle: vehicle.toEntity(),
    photoUrl: photoUrl,
  );

  Map<String, dynamic> toJson() => _$DriverModelToJson(this);
}
