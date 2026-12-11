part of 'vehicle_register_cubit.dart';

class VehicleRegisterState extends Equatable {
  const VehicleRegisterState({
    this.status = StateStatus.initial,
    this.fieldErrors = const {},
    this.failure,
    this.vehicle,
  });

  final StateStatus status;

  /// Server field errors keyed by API field (`registration_number`, ...).
  final Map<String, String> fieldErrors;
  final Failure? failure;

  /// The registered vehicle (201 response).
  final Vehicle? vehicle;

  String? get errorMessage => failure?.message;
  bool get isSubmitting => status.isLoading;

  @override
  List<Object?> get props => [status, fieldErrors, failure, vehicle];
}
