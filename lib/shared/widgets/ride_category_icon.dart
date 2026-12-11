import 'package:material_ui/material_ui.dart';

import '../enums/ride_category.dart';

extension RideCategoryIcon on RideCategory {
  IconData get icon => switch (this) {
    RideCategory.bike => Icons.two_wheeler_rounded,
    RideCategory.auto => Icons.electric_rickshaw_rounded,
    RideCategory.mini => Icons.directions_car_filled_rounded,
    RideCategory.sedan => Icons.local_taxi_rounded,
    RideCategory.premium => Icons.workspace_premium_rounded,
  };
}
