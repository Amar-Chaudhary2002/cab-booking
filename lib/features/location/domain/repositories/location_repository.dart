import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/entities/place.dart';
import '../../../../shared/enums/app_enums.dart';

/// Places from the backend: search, recents, bookmarks and addresses.
abstract interface class LocationRepository {
  /// Results are ranked by relevance and proximity to [near].
  Future<List<Place>> searchPlaces(String query, {GeoPoint? near});

  Future<List<Place>> getRecentPlaces();

  Future<List<SavedPlace>> getSavedPlaces();

  /// Saving a Home or Work place replaces the previous one.
  Future<SavedPlace> savePlace({
    required String label,
    required SavedPlaceType type,
    required Place place,
  });

  Future<void> deleteSavedPlace(String id);

  Future<Place> resolveAddress(GeoPoint point);
}
