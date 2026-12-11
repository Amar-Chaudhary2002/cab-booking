import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';

part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repository) : super(const LoginState());

  final AuthRepository _repository;

  Future<void> submit({
    required String emailOrPhone,
    required String password,
  }) async {
    if (state.isSubmitting) return;
    emit(const LoginState(status: StateStatus.loading));

    final result = await _repository.login(
      emailOrPhone: emailOrPhone,
      password: password,
    );

    emit(
      result.fold(
        (failure) => LoginState(
          status: StateStatus.failure,
          fieldErrors: _fieldErrorsFor(failure),
          failure: failure,
        ),
        (user) => LoginState(status: StateStatus.success, user: user),
      ),
    );
  }

  /// Decides, by HTTP status code, which errors belong under a field:
  ///
  /// * 400/422: the server's per-field validation errors.
  /// * 401: wrong credentials, shown under the password.
  /// * 403 (account disabled), 5xx, offline: no field, shown as a snackbar.
  static Map<String, String> _fieldErrorsFor(Failure failure) {
    if (failure is ValidationFailure) return failure.fieldErrors;
    if (failure.isUnauthorized) return {'password': failure.message};
    return const {};
  }

  /// Hides a server field error once the user edits that field.
  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    emit(
      LoginState(
        status: state.status,
        fieldErrors: Map.of(state.fieldErrors)..remove(field),
        user: state.user,
      ),
    );
  }
}
