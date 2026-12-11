import 'package:material_ui/material_ui.dart';

/// Raw palette. Widgets never use these directly: they read roles from
/// `Theme.of(context).colorScheme` or [AppSemanticColors] so light and dark
/// themes stay consistent.
abstract final class AppColors {
  // Brand
  static const Color violet = Color(0xFF5B3DF5);
  static const Color violetLight = Color(0xFF9D8BFF);
  static const Color violetContainer = Color(0xFFE8E3FF);
  static const Color violetDeep = Color(0xFF2E1A9E);
  static const Color mint = Color(0xFF12B886);
  static const Color mintLight = Color(0xFF38D9A9);

  // Neutrals ("ink")
  static const Color ink950 = Color(0xFF0B0C10);
  static const Color ink900 = Color(0xFF111318);
  static const Color ink850 = Color(0xFF171A20);
  static const Color ink800 = Color(0xFF1D2028);
  static const Color ink750 = Color(0xFF242832);
  static const Color ink700 = Color(0xFF2D323D);
  static const Color ink600 = Color(0xFF3D4350);
  static const Color ink500 = Color(0xFF5E6573);
  static const Color ink400 = Color(0xFF858C99);
  static const Color ink300 = Color(0xFFA9AFBB);
  static const Color ink200 = Color(0xFFD3D7DE);
  static const Color ink150 = Color(0xFFE2E5EA);
  static const Color ink100 = Color(0xFFECEEF2);
  static const Color ink50 = Color(0xFFF5F6F8);
  static const Color white = Color(0xFFFFFFFF);

  // Semantic
  static const Color success = Color(0xFF12B886);
  static const Color warning = Color(0xFFF59F00);
  static const Color error = Color(0xFFE03131);
  static const Color errorLight = Color(0xFFFF8787);
  static const Color info = Color(0xFF228BE6);

  // Fallback map, light
  static const Color mapLandLight = Color(0xFFEFF1F4);
  static const Color mapRoadLight = Color(0xFFFFFFFF);
  static const Color mapRoadMajorLight = Color(0xFFFFE8B3);
  static const Color mapParkLight = Color(0xFFD7F0E1);
  static const Color mapWaterLight = Color(0xFFCDE3F8);
  static const Color mapBlockLight = Color(0xFFE6E9EE);

  // Fallback map, dark
  static const Color mapLandDark = Color(0xFF161A21);
  static const Color mapRoadDark = Color(0xFF262B35);
  static const Color mapRoadMajorDark = Color(0xFF3A3423);
  static const Color mapParkDark = Color(0xFF15281F);
  static const Color mapWaterDark = Color(0xFF13233A);
  static const Color mapBlockDark = Color(0xFF1B1F27);
}

/// Colors outside the Material [ColorScheme] roles.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.info,
    required this.mapLand,
    required this.mapRoad,
    required this.mapRoadMajor,
    required this.mapPark,
    required this.mapWater,
    required this.mapBlock,
    required this.shadow,
  });

  static const light = AppSemanticColors(
    success: AppColors.success,
    onSuccess: AppColors.white,
    successContainer: Color(0xFFD6F5EA),
    warning: AppColors.warning,
    warningContainer: Color(0xFFFFF0CC),
    info: AppColors.info,
    mapLand: AppColors.mapLandLight,
    mapRoad: AppColors.mapRoadLight,
    mapRoadMajor: AppColors.mapRoadMajorLight,
    mapPark: AppColors.mapParkLight,
    mapWater: AppColors.mapWaterLight,
    mapBlock: AppColors.mapBlockLight,
    shadow: Color(0x1A111318),
  );

  static const dark = AppSemanticColors(
    success: AppColors.mintLight,
    onSuccess: AppColors.ink950,
    successContainer: Color(0xFF0E3A2C),
    warning: Color(0xFFFFC145),
    warningContainer: Color(0xFF3D2E0A),
    info: Color(0xFF74C0FC),
    mapLand: AppColors.mapLandDark,
    mapRoad: AppColors.mapRoadDark,
    mapRoadMajor: AppColors.mapRoadMajorDark,
    mapPark: AppColors.mapParkDark,
    mapWater: AppColors.mapWaterDark,
    mapBlock: AppColors.mapBlockDark,
    shadow: Color(0x66000000),
  );

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color info;
  final Color mapLand;
  final Color mapRoad;
  final Color mapRoadMajor;
  final Color mapPark;
  final Color mapWater;
  final Color mapBlock;
  final Color shadow;

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? info,
    Color? mapLand,
    Color? mapRoad,
    Color? mapRoadMajor,
    Color? mapPark,
    Color? mapWater,
    Color? mapBlock,
    Color? shadow,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      info: info ?? this.info,
      mapLand: mapLand ?? this.mapLand,
      mapRoad: mapRoad ?? this.mapRoad,
      mapRoadMajor: mapRoadMajor ?? this.mapRoadMajor,
      mapPark: mapPark ?? this.mapPark,
      mapWater: mapWater ?? this.mapWater,
      mapBlock: mapBlock ?? this.mapBlock,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      info: Color.lerp(info, other.info, t)!,
      mapLand: Color.lerp(mapLand, other.mapLand, t)!,
      mapRoad: Color.lerp(mapRoad, other.mapRoad, t)!,
      mapRoadMajor: Color.lerp(mapRoadMajor, other.mapRoadMajor, t)!,
      mapPark: Color.lerp(mapPark, other.mapPark, t)!,
      mapWater: Color.lerp(mapWater, other.mapWater, t)!,
      mapBlock: Color.lerp(mapBlock, other.mapBlock, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}
