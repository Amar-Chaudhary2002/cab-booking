import 'package:equatable/equatable.dart';

import '../enums/review_status.dart';

/// A driver profile (`DriverResponse` / `AdminDriverResponse`).
class DriverAccount extends Equatable {
  const DriverAccount({
    required this.id,
    required this.userId,
    required this.licenseNumber,
    required this.approvalStatus,
    required this.isOnline,
    this.createdAt,
  });

  final int id;
  final int userId;
  final String licenseNumber;
  final ReviewStatus approvalStatus;
  final bool isOnline;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    userId,
    licenseNumber,
    approvalStatus,
    isOnline,
    createdAt,
  ];
}
