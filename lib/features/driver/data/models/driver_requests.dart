import '../../../../shared/models/driver_models.dart';

/// Body of `POST /drivers/register`.
class DriverRegisterRequest {
  const DriverRegisterRequest({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.password,
    required this.licenseNumber,
  });

  final String fullName;
  final String email;
  final String phone;
  final String password;
  final String licenseNumber;

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'email': email,
    'phone': phone,
    'password': password,
    'license_number': licenseNumber,
  };
}

/// Response of `POST /drivers/register` (201).
class DriverRegistrationResponse {
  const DriverRegistrationResponse({
    required this.message,
    required this.userId,
    required this.driver,
  });

  factory DriverRegistrationResponse.fromJson(Map<String, dynamic> json) =>
      DriverRegistrationResponse(
        message: json['message'] as String? ?? '',
        userId: (json['user_id'] as num).toInt(),
        driver: DriverAccountModel.fromJson(
          json['driver'] as Map<String, dynamic>,
        ),
      );

  final String message;
  final int userId;
  final DriverAccountModel driver;
}

/// Body of `POST /drivers/me/vehicles`.
class VehicleRegisterRequest {
  const VehicleRegisterRequest({
    required this.categoryId,
    required this.registrationNumber,
    required this.make,
    required this.model,
    required this.color,
  });

  final int categoryId;
  final String registrationNumber;
  final String make;
  final String model;
  final String color;

  Map<String, dynamic> toJson() => {
    'category_id': categoryId,
    'registration_number': registrationNumber,
    'make': make,
    'model': model,
    'color': color,
  };
}

/// A picked file for `POST /drivers/me/documents`.
class UploadFile {
  const UploadFile({required this.name, this.path, this.bytes})
    : assert(path != null || bytes != null, 'path or bytes is required');

  final String name;

  /// Set on mobile/desktop.
  final String? path;

  /// Set on web (no file system path).
  final List<int>? bytes;
}
