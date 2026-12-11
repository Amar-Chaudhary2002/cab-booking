part of 'login_cubit.dart';

class LoginState extends Equatable {
  const LoginState({
    this.status = StateStatus.initial,
    this.fieldErrors = const {},
    this.failure,
    this.user,
  });

  final StateStatus status;

  /// Server-side field errors, keyed by API field (`email_or_phone`, ...).
  final Map<String, String> fieldErrors;

  /// Non-field error shown as a snackbar.
  final Failure? failure;

  /// User-facing text of [failure]; its HTTP code is `failure.statusCode`.
  String? get errorMessage => failure?.message;
  final AppUser? user;

  bool get isSubmitting => status == StateStatus.loading;

  @override
  List<Object?> get props => [status, fieldErrors, failure, user];
}
