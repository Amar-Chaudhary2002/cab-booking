import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/enums/location_access_status.dart';
import '../repositories/device_location_repository.dart';
import '../repositories/location_repository.dart';

class SearchPlacesParams extends Equatable {
  const SearchPlacesParams(this.query, {this.near});

  final String query;
  final GeoPoint? near;

  @override
  List<Object?> get props => [query, near];
}

class SearchPlaces implements UseCase<List<Place>, SearchPlacesParams> {
  const SearchPlaces(this._repository);

  static const int minQueryLength = 2;

  final LocationRepository _repository;

  @override
  Future<List<Place>> call(SearchPlacesParams params) async {
    final query = params.query.trim();
    if (query.length < minQueryLength) return [];
    return _repository.searchPlaces(query, near: params.near);
  }
}

class GetRecentPlaces implements UseCase<List<Place>, NoParams> {
  const GetRecentPlaces(this._repository);

  final LocationRepository _repository;

  @override
  Future<List<Place>> call([NoParams _ = const NoParams()]) =>
      _repository.getRecentPlaces();
}

class GetSavedPlaces implements UseCase<List<SavedPlace>, NoParams> {
  const GetSavedPlaces(this._repository);

  final LocationRepository _repository;

  @override
  Future<List<SavedPlace>> call([NoParams _ = const NoParams()]) =>
      _repository.getSavedPlaces();
}

class SavePlaceParams extends Equatable {
  const SavePlaceParams({required this.type, required this.place, this.label});

  final SavedPlaceType type;
  final Place place;

  /// Required for [SavedPlaceType.other]; Home/Work use their default label.
  final String? label;

  @override
  List<Object?> get props => [type, place, label];
}

class SavePlace implements UseCase<SavedPlace, SavePlaceParams> {
  const SavePlace(this._repository);

  final LocationRepository _repository;

  @override
  Future<SavedPlace> call(SavePlaceParams params) async {
    final label = switch (params.type) {
      SavedPlaceType.home => 'Home',
      SavedPlaceType.work => 'Work',
      SavedPlaceType.other => params.label?.trim() ?? '',
    };
    if (label.isEmpty) {
      throw const ValidationFailure(
        'Give this place a name',
        fieldErrors: {'label': 'Give this place a name'},
      );
    }
    if (label.length > 30) {
      throw const ValidationFailure(
        'Keep the name under 30 characters',
        fieldErrors: {'label': 'Keep the name under 30 characters'},
      );
    }
    return _repository.savePlace(
      label: label,
      type: params.type,
      place: params.place,
    );
  }
}

class DeleteSavedPlace implements UseCase<void, String> {
  const DeleteSavedPlace(this._repository);

  final LocationRepository _repository;

  @override
  Future<void> call(String id) => _repository.deleteSavedPlace(id);
}

class ResolveAddress implements UseCase<Place, GeoPoint> {
  const ResolveAddress(this._repository);

  final LocationRepository _repository;

  @override
  Future<Place> call(GeoPoint point) => _repository.resolveAddress(point);
}

/// The user's position and the address to use as pickup.
class UserLocation extends Equatable {
  const UserLocation({required this.position, required this.address});

  final GeoPoint position;
  final Place address;

  @override
  List<Object?> get props => [position, address];
}

/// Requests permission when needed, gets a fix and resolves its address.
///
/// The address lookup is not essential: if it fails, a generic "Current
/// location" place is returned so the user can still book.
class LocateUser implements UseCase<UserLocation, NoParams> {
  const LocateUser({required this._device, required this._places});

  final DeviceLocationRepository _device;
  final LocationRepository _places;

  @override
  Future<UserLocation> call([NoParams _ = const NoParams()]) async {
    var access = await _device.checkAccess();
    if (access == LocationAccessStatus.denied) {
      access = await _device.requestAccess();
    }
    switch (access) {
      case LocationAccessStatus.serviceDisabled:
        throw const LocationServiceDisabledFailure();
      case LocationAccessStatus.denied:
        throw const LocationPermissionFailure();
      case LocationAccessStatus.permanentlyDenied:
        throw const LocationPermissionFailure(permanentlyDenied: true);
      case LocationAccessStatus.granted:
        break;
    }

    // Throws a Failure (e.g. timeout) that the cubit catches.
    final point = await _device.getCurrentPosition();

    Place address;
    try {
      address = await _places.resolveAddress(point);
    } on Failure {
      // Not essential: fall back to the coordinates.
      address = currentLocationPlace(point);
    }
    return UserLocation(position: point, address: address);
  }

  static Place currentLocationPlace(GeoPoint point) => Place(
    id: 'current_location',
    name: 'Current location',
    address:
        '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
    location: point,
  );
}

enum LocationSettingsTarget { app, system }

class OpenLocationSettings {
  const OpenLocationSettings(this._device);

  final DeviceLocationRepository _device;

  Future<bool> call(LocationSettingsTarget target) => switch (target) {
    LocationSettingsTarget.app => _device.openAppSettings(),
    LocationSettingsTarget.system => _device.openLocationSettings(),
  };
}
