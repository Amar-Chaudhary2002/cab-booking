import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/vehicle.dart';
import '../../domain/repositories/driver_repository.dart';

part 'vehicle_register_state.dart';

class VehicleRegisterCubit extends Cubit<VehicleRegisterState> {
  VehicleRegisterCubit(this._repository) : super(const VehicleRegisterState());

  final DriverRepository _repository;

  Future<void> submit({
    required int categoryId,
    required String registrationNumber,
    required String make,
    required String model,
    required String color,
  }) async {
    if (state.isSubmitting) return;
    emit(const VehicleRegisterState(status: StateStatus.loading));

    final result = await _repository.registerVehicle(
      categoryId: categoryId,
      registrationNumber: registrationNumber,
      make: make,
      model: model,
      color: color,
    );

    emit(
      result.fold(
        (failure) => VehicleRegisterState(
          status: StateStatus.failure,
          // 422: per-field errors. 409: registration number already used.
          fieldErrors: failure is ValidationFailure ? failure.fieldErrors : {},
          failure: failure,
        ),
        (vehicle) =>
            VehicleRegisterState(status: StateStatus.success, vehicle: vehicle),
      ),
    );
  }

  void clearFieldError(String field) {
    if (!state.fieldErrors.containsKey(field)) return;
    emit(
      VehicleRegisterState(
        status: state.status,
        fieldErrors: Map.of(state.fieldErrors)..remove(field),
      ),
    );
  }
}
