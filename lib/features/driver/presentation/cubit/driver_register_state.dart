part of 'driver_register_cubit.dart';

class DriverRegisterState extends Equatable {
  const DriverRegisterState({
    this.status = StateStatus.initial,
    this.fieldErrors = const {},
    this.failure,
    this.driver,
    this.user,
  });

  final StateStatus status;

  /// Server field errors keyed by API field (`license_number`, `email`, ...).
  final Map<String, String> fieldErrors;
  final Failure? failure;

  /// Created driver profile (approval status starts as pending).
  final DriverAccount? driver;

  /// Set when the automatic sign-in after registration worked.
  final AppUser? user;

  String? get errorMessage => failure?.message;
  bool get isSubmitting => status.isLoading;

  @override
  List<Object?> get props => [status, fieldErrors, failure, driver, user];
}
