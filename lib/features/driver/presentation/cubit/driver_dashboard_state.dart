part of 'driver_dashboard_cubit.dart';

class DriverDashboardState extends Equatable {
  const DriverDashboardState({
    this.documents = const [],
    this.vehicles = const [],
  });

  /// Latest upload per document type.
  final List<DriverDocument> documents;
  final List<Vehicle> vehicles;

  bool hasDocument(String documentType) =>
      documents.any((d) => d.documentType == documentType);

  DriverDashboardState copyWith({
    List<DriverDocument>? documents,
    List<Vehicle>? vehicles,
  }) => DriverDashboardState(
    documents: documents ?? this.documents,
    vehicles: vehicles ?? this.vehicles,
  );

  @override
  List<Object?> get props => [documents, vehicles];
}
