import 'package:equatable/equatable.dart';

import '../enums/ride_category.dart';

class Vehicle extends Equatable {
  const Vehicle({
    required this.model,
    required this.color,
    required this.plateNumber,
    required this.category,
  });

  final String model;
  final String color;
  final String plateNumber;
  final RideCategory category;

  @override
  List<Object?> get props => [model, color, plateNumber, category];
}

class Driver extends Equatable {
  const Driver({
    required this.id,
    required this.name,
    required this.rating,
    required this.totalTrips,
    required this.phoneNumber,
    required this.vehicle,
    this.photoUrl,
  });

  final String id;
  final String name;
  final double rating;
  final int totalTrips;

  /// Masked/proxy number; the real number is never exposed to passengers.
  final String phoneNumber;
  final Vehicle vehicle;
  final String? photoUrl;

  @override
  List<Object?> get props => [
    id,
    name,
    rating,
    totalTrips,
    phoneNumber,
    vehicle,
    photoUrl,
  ];
}
