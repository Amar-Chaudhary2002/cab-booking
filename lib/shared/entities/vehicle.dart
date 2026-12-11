import 'package:equatable/equatable.dart';

/// A driver's vehicle (`VehicleResponse` / `AdminVehicleResponse`).
/// [isActive] is the admin approval.
class Vehicle extends Equatable {
  const Vehicle({
    required this.id,
    required this.driverId,
    required this.categoryId,
    required this.registrationNumber,
    required this.make,
    required this.model,
    required this.color,
    required this.isActive,
    this.createdAt,
  });

  final int id;
  final int driverId;
  final int categoryId;
  final String registrationNumber;
  final String make;
  final String model;
  final String color;
  final bool isActive;
  final DateTime? createdAt;

  String get title => '$make $model';

  @override
  List<Object?> get props => [
    id,
    driverId,
    categoryId,
    registrationNumber,
    make,
    model,
    color,
    isActive,
    createdAt,
  ];
}
