import 'package:material_ui/material_ui.dart';

/// Type scale. Uses the platform font (Roboto / SF Pro) so no font download is
/// needed at runtime; weights and spacing give the brand character.
abstract final class AppTextStyles {
  static TextTheme textTheme(Color onSurface, Color onSurfaceVariant) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.3,
      double spacing = 0,
      Color? color,
    }) => TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? onSurface,
    );

    return TextTheme(
      displayLarge: style(48, FontWeight.w800, height: 1.1, spacing: -1),
      displayMedium: style(40, FontWeight.w800, height: 1.1, spacing: -0.8),
      displaySmall: style(32, FontWeight.w800, height: 1.15, spacing: -0.6),
      headlineLarge: style(30, FontWeight.w700, height: 1.2, spacing: -0.5),
      headlineMedium: style(26, FontWeight.w700, height: 1.2, spacing: -0.4),
      headlineSmall: style(22, FontWeight.w700, height: 1.25, spacing: -0.2),
      titleLarge: style(20, FontWeight.w700, spacing: -0.1),
      titleMedium: style(16, FontWeight.w600),
      titleSmall: style(14, FontWeight.w600),
      bodyLarge: style(16, FontWeight.w400, height: 1.45),
      bodyMedium: style(14, FontWeight.w400, height: 1.45),
      bodySmall: style(
        12,
        FontWeight.w400,
        height: 1.4,
        color: onSurfaceVariant,
      ),
      labelLarge: style(15, FontWeight.w600, spacing: 0.1),
      labelMedium: style(13, FontWeight.w500, spacing: 0.1),
      labelSmall: style(11, FontWeight.w600, spacing: 0.4),
    );
  }

  /// Figures that do not shift width as values change (fares, timers, ETAs).
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];
}
