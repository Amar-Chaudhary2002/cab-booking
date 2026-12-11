import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
part 'register_state.dart';

/// Creates the account, then signs in with the same credentials so the user
/// lands on home without typing them again.
class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._repository) : super(const RegisterState());

  final AuthRepository _repository;

  Future<void> submit({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (state.isSubmitting) return;
    emit(const RegisterState(status: StateStatus.loading));

    final registered = await _repository.register(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
    );

    final failure = registered.failureOrNull;
    if (failure != null) {
      emit(
        RegisterState(
          status: StateStatus.failure,
          // 400/422 carry per-field errors; 409 (account exists), 5xx and
          // offline are page-level and shown as a snackbar.
          fieldErrors: failure is ValidationFailure ? failure.fieldErrors : {},
          failure: failure,
        ),
      );
      return;
    }

    final loggedIn = await _repository.login(
      emailOrPhone: email,
      password: password,
    );
    emit(
      RegisterState(status: StateStatus.success, user: loggedIn.valueOrNull),
    );
  }

  /// Hides a server field error once the user edits that field.
  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    emit(
      RegisterState(
        status: state.status,
        fieldErrors: Map.of(state.fieldErrors)..remove(field),
        user: state.user,
      ),
    );
  }
}
