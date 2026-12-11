import '../../../../shared/models/place_model.dart';
import '../models/location_models.dart';

abstract interface class LocationDataSource {
  Future<List<PlaceModel>> search(String query, {double? lat, double? lng});
  Future<List<PlaceModel>> getRecent();
  Future<List<SavedPlaceModel>> getSaved();
  Future<SavedPlaceModel> savePlace(SavePlaceRequest request);
  Future<void> deleteSavedPlace(String id);
  Future<PlaceModel> reverseGeocode(double lat, double lng);
}
