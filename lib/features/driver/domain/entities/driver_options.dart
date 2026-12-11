import 'package:equatable/equatable.dart';

/// Choices the driver forms offer.
///
/// The API takes `document_type` as free text and `category_id` as a number,
/// and has no endpoint that lists them, so they live here. Keep them in sync
/// with the backend.
abstract final class DriverOptions {
  static const List<DocumentTypeOption> documentTypes = [
    DocumentTypeOption('driving_license', 'Driving licence'),
    DocumentTypeOption('vehicle_registration', 'Vehicle registration (RC)'),
    DocumentTypeOption('vehicle_insurance', 'Vehicle insurance'),
    DocumentTypeOption('id_proof', 'ID proof (Aadhaar / PAN)'),
    DocumentTypeOption('profile_photo', 'Profile photo'),
  ];

  static const List<VehicleCategoryOption> vehicleCategories = [
    VehicleCategoryOption(1, 'Bike'),
    VehicleCategoryOption(2, 'Auto'),
    VehicleCategoryOption(3, 'Mini'),
    VehicleCategoryOption(4, 'Sedan'),
    VehicleCategoryOption(5, 'SUV'),
  ];

  static String categoryName(int id) => vehicleCategories
      .firstWhere(
        (c) => c.id == id,
        orElse: () => VehicleCategoryOption(id, 'Category $id'),
      )
      .name;
}

class DocumentTypeOption extends Equatable {
  const DocumentTypeOption(this.value, this.label);

  /// Sent as `document_type`.
  final String value;
  final String label;

  @override
  List<Object?> get props => [value, label];
}

class VehicleCategoryOption extends Equatable {
  const VehicleCategoryOption(this.id, this.name);

  /// Sent as `category_id`.
  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
