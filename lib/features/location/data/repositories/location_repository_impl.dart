import '../../../../core/error/exception_mapper.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/place_model.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_data_source.dart';
import '../models/location_models.dart';

class LocationRepositoryImpl implements LocationRepository {
  const LocationRepositoryImpl(this._remote);

  final LocationDataSource _remote;

  @override
  Future<List<Place>> searchPlaces(String query, {GeoPoint? near}) =>
      guardApiCall(() async {
        final results = await _remote.search(
          query,
          lat: near?.latitude,
          lng: near?.longitude,
        );
        return results.map((p) => p.toEntity()).toList();
      });

  @override
  Future<List<Place>> getRecentPlaces() => guardApiCall(
    () async => (await _remote.getRecent()).map((p) => p.toEntity()).toList(),
  );

  @override
  Future<List<SavedPlace>> getSavedPlaces() => guardApiCall(() async {
    final saved = (await _remote.getSaved()).map((p) => p.toEntity()).toList();
    // Home first, then Work, then custom places alphabetically.
    saved.sort((a, b) {
      final byType = a.type.index.compareTo(b.type.index);
      return byType != 0 ? byType : a.label.compareTo(b.label);
    });
    return saved;
  });

  @override
  Future<SavedPlace> savePlace({
    required String label,
    required SavedPlaceType type,
    required Place place,
  }) => guardApiCall(
    () async => (await _remote.savePlace(
      SavePlaceRequest(
        label: label,
        type: type,
        place: PlaceModel.fromEntity(place),
      ),
    )).toEntity(),
  );

  @override
  Future<void> deleteSavedPlace(String id) => guardApiCall(() async {
    await _remote.deleteSavedPlace(id);
  });

  @override
  Future<Place> resolveAddress(GeoPoint point) => guardApiCall(
    () async => (await _remote.reverseGeocode(
      point.latitude,
      point.longitude,
    )).toEntity(),
  );
}
