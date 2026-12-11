import 'package:equatable/equatable.dart';

import '../enums/app_enums.dart';
import 'geo_point.dart';

/// A named location: a search result, a recent destination or a pickup.
class Place extends Equatable {
  const Place({
    required this.id,
    required this.name,
    required this.address,
    required this.location,
  });

  final String id;
  final String name;
  final String address;
  final GeoPoint location;

  @override
  List<Object?> get props => [id, name, address, location];
}

/// A place the user bookmarked as Home, Work or a custom label.
class SavedPlace extends Equatable {
  const SavedPlace({
    required this.id,
    required this.label,
    required this.type,
    required this.place,
  });

  final String id;
  final String label;
  final SavedPlaceType type;
  final Place place;

  @override
  List<Object?> get props => [id, label, type, place];
}
