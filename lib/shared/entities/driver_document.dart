import 'package:equatable/equatable.dart';

import '../enums/review_status.dart';

/// An uploaded driver document (`DriverDocumentResponse` /
/// `AdminDocumentResponse`).
class DriverDocument extends Equatable {
  const DriverDocument({
    required this.id,
    required this.driverId,
    required this.documentType,
    required this.verificationStatus,
    this.uploadedAt,
  });

  final int id;
  final int driverId;
  final String documentType;
  final ReviewStatus verificationStatus;
  final DateTime? uploadedAt;

  /// `driving_license` -> `Driving license`.
  String get documentLabel {
    final text = documentType.replaceAll('_', ' ').trim();
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }

  @override
  List<Object?> get props => [
    id,
    driverId,
    documentType,
    verificationStatus,
    uploadedAt,
  ];
}
