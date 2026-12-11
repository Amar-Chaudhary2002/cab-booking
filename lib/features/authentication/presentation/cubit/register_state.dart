part of 'register_cubit.dart';

class RegisterState extends Equatable {
  const RegisterState({
    this.status = StateStatus.initial,
    this.fieldErrors = const {},
    this.failure,
    this.user,
  });

  final StateStatus status;

  /// Server-side field errors, keyed by API field (`email`, `phone`, ...).
  final Map<String, String> fieldErrors;

  /// Non-field error shown as a snackbar.
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;

  /// Set when the account was created *and* the automatic sign-in worked.
  /// Null on success means: account created, please sign in.
  final AppUser? user;

  bool get isSubmitting => status == StateStatus.loading;

  @override
  List<Object?> get props => [status, fieldErrors, failure, user];
}
