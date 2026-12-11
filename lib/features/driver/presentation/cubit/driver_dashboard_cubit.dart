import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/entities/vehicle.dart';

part 'driver_dashboard_state.dart';

/// What the driver submitted for review in this session.
///
/// The API has no "my documents / my vehicles" endpoint yet, so the
/// dashboard shows the responses of the uploads made on this device.
class DriverDashboardCubit extends Cubit<DriverDashboardState> {
  DriverDashboardCubit() : super(const DriverDashboardState());

  void documentUploaded(DriverDocument document) => emit(
    state.copyWith(
      documents: [
        document,
        ...state.documents.where(
          (d) => d.documentType != document.documentType,
        ),
      ],
    ),
  );

  void vehicleRegistered(Vehicle vehicle) =>
      emit(state.copyWith(vehicles: [vehicle, ...state.vehicles]));

  /// Called when the signed-in user changes.
  void reset() => emit(const DriverDashboardState());
}
