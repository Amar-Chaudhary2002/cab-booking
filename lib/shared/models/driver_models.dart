import '../entities/driver_account.dart';
import '../entities/driver_document.dart';
import '../entities/vehicle.dart';
import '../enums/review_status.dart';

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

/// `DriverResponse` and `AdminDriverResponse`.
class DriverAccountModel {
  const DriverAccountModel(this.json);

  factory DriverAccountModel.fromJson(Map<String, dynamic> json) =>
      DriverAccountModel(json);

  final Map<String, dynamic> json;

  DriverAccount toEntity() => DriverAccount(
    id: (json['id'] as num).toInt(),
    userId: (json['user_id'] as num).toInt(),
    licenseNumber: json['license_number'] as String? ?? '',
    approvalStatus: ReviewStatus.parse(json['approval_status'] as String?),
    isOnline: json['is_online'] as bool? ?? false,
    createdAt: _date(json['created_at']),
  );
}

/// `DriverDocumentResponse` and `AdminDocumentResponse`.
class DriverDocumentModel {
  const DriverDocumentModel(this.json);

  factory DriverDocumentModel.fromJson(Map<String, dynamic> json) =>
      DriverDocumentModel(json);

  final Map<String, dynamic> json;

  DriverDocument toEntity() => DriverDocument(
    id: (json['id'] as num).toInt(),
    driverId: (json['driver_id'] as num).toInt(),
    documentType: json['document_type'] as String? ?? '',
    verificationStatus: ReviewStatus.parse(
      json['verification_status'] as String?,
    ),
    uploadedAt: _date(json['uploaded_at']),
  );
}

/// `VehicleResponse` and `AdminVehicleResponse`.
class VehicleModel {
  const VehicleModel(this.json);

  factory VehicleModel.fromJson(Map<String, dynamic> json) =>
      VehicleModel(json);

  final Map<String, dynamic> json;

  Vehicle toEntity() => Vehicle(
    id: (json['id'] as num).toInt(),
    driverId: (json['driver_id'] as num).toInt(),
    categoryId: (json['category_id'] as num).toInt(),
    registrationNumber: json['registration_number'] as String? ?? '',
    make: json['make'] as String? ?? '',
    model: json['model'] as String? ?? '',
    color: json['color'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? false,
    createdAt: _date(json['created_at']),
  );
}

/// Turns a JSON array response into entities.
List<T> parseList<T>(Object? data, T Function(Map<String, dynamic>) parse) =>
    (data as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(parse)
        .toList();
