import 'package:json_annotation/json_annotation.dart';

import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/models/json_converters.dart';
import '../../../../shared/models/place_model.dart';

part 'location_models.g.dart';

/// `POST /locations/saved`
@JsonSerializable()
class SavePlaceRequest {
  const SavePlaceRequest({
    required this.label,
    required this.type,
    required this.place,
  });

  factory SavePlaceRequest.fromJson(Map<String, dynamic> json) =>
      _$SavePlaceRequestFromJson(json);

  final String label;
  @SavedPlaceTypeConverter()
  final SavedPlaceType type;
  final PlaceModel place;

  Map<String, dynamic> toJson() => _$SavePlaceRequestToJson(this);
}
