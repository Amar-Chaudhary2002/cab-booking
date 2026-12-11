import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/app_user.dart';
import '../../../../shared/entities/driver_account.dart';
import '../../../authentication/domain/repositories/auth_repository.dart';
import '../../domain/repositories/driver_repository.dart';

part 'driver_register_state.dart';

/// Creates the driver account (201), then signs in with the same credentials
/// so the driver lands in the driver section.
class DriverRegisterCubit extends Cubit<DriverRegisterState> {
  DriverRegisterCubit({
    required this._driverRepository,
    required this._authRepository,
  }) : super(const DriverRegisterState());

  final DriverRepository _driverRepository;
  final AuthRepository _authRepository;

  Future<void> submit({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String licenseNumber,
  }) async {
    if (state.isSubmitting) return;
    emit(const DriverRegisterState(status: StateStatus.loading));

    final registered = await _driverRepository.register(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      licenseNumber: licenseNumber,
    );

    final failure = registered.failureOrNull;
    if (failure != null) {
      emit(
        DriverRegisterState(
          status: StateStatus.failure,
          // 400/422: per-field errors. 409 (already registered), 5xx and
          // offline are page-level.
          fieldErrors: failure is ValidationFailure ? failure.fieldErrors : {},
          failure: failure,
        ),
      );
      return;
    }

    final loggedIn = await _authRepository.login(
      emailOrPhone: email,
      password: password,
    );
    emit(
      DriverRegisterState(
        status: StateStatus.success,
        driver: registered.valueOrNull,
        user: loggedIn.valueOrNull,
      ),
    );
  }

  /// Hides a server field error once the user edits that field.
  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    emit(
      DriverRegisterState(
        status: state.status,
        fieldErrors: Map.of(state.fieldErrors)..remove(field),
        driver: state.driver,
        user: state.user,
      ),
    );
  }
}
