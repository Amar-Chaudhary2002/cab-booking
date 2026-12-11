import '../../../../core/mock/mock_api_simulator.dart';
import '../../../../core/mock/mock_database.dart';
import '../../../../core/mock/mock_session.dart';
import '../../../../core/mock/mock_tables.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/entities/geo_point.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';
import '../../../../shared/models/place_model.dart';
import '../models/location_models.dart';
import 'location_data_source.dart';
import 'location_mock_catalogue.dart';

/// In-app implementation of the location endpoints, scoped per user like a
/// real backend.
class LocationMockDataSource implements LocationDataSource {
  LocationMockDataSource({
    required this._simulator,
    required MockDatabase database,
    required this._session,
  }) : _db = database;

  static const String savedTable = 'saved_places';
  static const String recentTable = MockTables.recentPlaces;
  static const String _seededTable = 'location_seeded_users';
  static const int _maxResults = 8;
  static const int _maxRecent = 6;

  final MockApiSimulator _simulator;
  final MockDatabase _db;
  final MockSession _session;

  /// Records a destination as recent (see [MockBackendEvents]).
  static void recordRecent(
    MockDatabase db,
    String userId,
    Map<String, dynamic> place,
  ) => MockBackendEvents.recordRecentPlace(db, userId, place);

  @override
  Future<List<PlaceModel>> search(String query, {double? lat, double? lng}) =>
      _simulator(() {
        final terms = query.toLowerCase().split(RegExp(r'\s+'))
          ..removeWhere((t) => t.isEmpty);
        final near = lat != null && lng != null ? GeoPoint(lat, lng) : null;

        final matches = LocationMockCatalogue.places
            .where((place) {
              final haystack = '${place['name']} ${place['address']}'
                  .toLowerCase();
              return terms.every(haystack.contains);
            })
            .map(PlaceModel.fromJson)
            .toList();

        if (near != null) {
          matches.sort(
            (a, b) => near
                .distanceKmTo(a.location.toEntity())
                .compareTo(near.distanceKmTo(b.location.toEntity())),
          );
        }
        return matches.take(_maxResults).toList();
      }, latency: const Duration(milliseconds: 280));

  @override
  Future<List<PlaceModel>> getRecent() => _simulator(() async {
    final userId = await _seededUser();
    final rows = _db.where(recentTable, (row) => row['user_id'] == userId)
      ..sort(
        (a, b) => (b['used_at'] as String).compareTo(a['used_at'] as String),
      );
    return rows
        .take(_maxRecent)
        .map((row) => PlaceModel.fromJson(row['place'] as Map<String, dynamic>))
        .toList();
  });

  @override
  Future<List<SavedPlaceModel>> getSaved() => _simulator(() async {
    final userId = await _seededUser();
    return _db
        .where(savedTable, (row) => row['user_id'] == userId)
        .map(SavedPlaceModel.fromJson)
        .toList();
  });

  @override
  Future<SavedPlaceModel> savePlace(SavePlaceRequest request) =>
      _simulator(() async {
        final userId = await _seededUser();
        final type = const SavedPlaceTypeConverter().toJson(request.type);

        // Home and Work are unique per user: replace the previous one.
        if (request.type != SavedPlaceType.other) {
          final previous = _db.where(
            savedTable,
            (row) => row['user_id'] == userId && row['type'] == type,
          );
          for (final row in previous) {
            _db.delete(savedTable, row['id'] as String);
          }
        }

        final id = _db.nextId('sav');
        final row = {
          'id': id,
          'user_id': userId,
          'label': request.label,
          'type': type,
          'place': request.place.toJson(),
        };
        _db.upsert(savedTable, id, row);
        return SavedPlaceModel.fromJson(row);
      });

  @override
  Future<void> deleteSavedPlace(String id) => _simulator(() async {
    final userId = await _seededUser();
    final row = _db.find(savedTable, id);
    if (row == null || row['user_id'] != userId) {
      throw const NotFoundException('Saved place not found');
    }
    _db.delete(savedTable, id);
  });

  @override
  Future<PlaceModel> reverseGeocode(double lat, double lng) => _simulator(() {
    final point = GeoPoint(lat, lng);
    Map<String, dynamic>? nearest;
    var nearestKm = double.infinity;
    for (final place in LocationMockCatalogue.places) {
      final location = place['location'] as Map<String, dynamic>;
      final km = point.distanceKmTo(
        GeoPoint(location['lat'] as double, location['lng'] as double),
      );
      if (km < nearestKm) {
        nearestKm = km;
        nearest = place;
      }
    }

    final coordinates = '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
    if (nearest == null || nearestKm > 1.5) {
      return PlaceModel.fromJson({
        'id': 'geo_${lat.toStringAsFixed(5)}_${lng.toStringAsFixed(5)}',
        'name': 'Pinned location',
        'address': coordinates,
        'location': {'lat': lat, 'lng': lng},
      });
    }
    return PlaceModel.fromJson({
      'id': 'geo_${nearest['id']}',
      'name': 'Near ${nearest['name']}',
      'address': nearest['address'],
      'location': {'lat': lat, 'lng': lng},
    });
  }, latency: const Duration(milliseconds: 250));

  /// Resolves the current user and seeds the demo account's sample data once.
  Future<String> _seededUser() async {
    final userId = await _session.requireUserId();
    if (_db.find(_seededTable, userId) != null) return userId;
    _db.upsert(_seededTable, userId, {'seeded': true});

    if (userId == MockAuthConstants.demoUserId) {
      for (final (type, label, placeId) in [
        ('home', 'Home', LocationMockCatalogue.demoHomeId),
        ('work', 'Work', LocationMockCatalogue.demoWorkId),
      ]) {
        final id = _db.nextId('sav');
        _db.upsert(savedTable, id, {
          'id': id,
          'user_id': userId,
          'label': label,
          'type': type,
          'place': LocationMockCatalogue.byId(placeId),
        });
      }
      final now = DateTime.now().toUtc();
      const recents = LocationMockCatalogue.demoRecentIds;
      for (var i = 0; i < recents.length; i++) {
        final id = _db.nextId('rec');
        _db.upsert(recentTable, id, {
          'id': id,
          'user_id': userId,
          'place': LocationMockCatalogue.byId(recents[i]),
          'used_at': now.subtract(Duration(days: i + 1)).toIso8601String(),
        });
      }
    }
    return userId;
  }
}
