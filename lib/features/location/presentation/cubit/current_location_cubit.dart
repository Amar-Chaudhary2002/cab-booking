import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../domain/entities/location_defaults.dart';
import '../../domain/usecases/location_usecases.dart';

part 'current_location_state.dart';

class CurrentLocationCubit extends Cubit<CurrentLocationState> {
  CurrentLocationCubit({
    required this._locateUser,
    required this._resolveAddress,
    required OpenLocationSettings openLocationSettings,
  }) : _openSettings = openLocationSettings,
       super(const CurrentLocationState());

  final LocateUser _locateUser;
  final ResolveAddress _resolveAddress;
  final OpenLocationSettings _openSettings;

  Future<void> locate() async {
    if (state.isLocating) return;
    emit(
      CurrentLocationState(
        status: CurrentLocationStatus.locating,
        position: state.position,
        address: state.address,
      ),
    );

    final result = await _locateUser();
    switch (result) {
      case Ok(:final value):
        emit(
          CurrentLocationState(
            status: CurrentLocationStatus.located,
            position: value.position,
            address: value.address,
          ),
        );
      case Err(:final failure):
        final status = switch (failure) {
          LocationPermissionFailure(permanentlyDenied: true) =>
            CurrentLocationStatus.permissionPermanentlyDenied,
          LocationPermissionFailure() => CurrentLocationStatus.permissionDenied,
          LocationServiceDisabledFailure() =>
            CurrentLocationStatus.serviceDisabled,
          _ => CurrentLocationStatus.unavailable,
        };
        // Keep the app usable with an approximate pickup.
        const fallback = LocationDefaults.fallbackCenter;
        final address = await _resolveAddress(fallback);
        emit(
          CurrentLocationState(
            status: status,
            address:
                address.valueOrNull ??
                LocateUser.currentLocationPlace(fallback),
            message: failure.message,
          ),
        );
    }
  }

  /// Opens the settings screen that fixes the current problem.
  Future<void> openSettings() async {
    final target = state.status == CurrentLocationStatus.serviceDisabled
        ? LocationSettingsTarget.system
        : LocationSettingsTarget.app;
    await _openSettings(target);
  }
}
