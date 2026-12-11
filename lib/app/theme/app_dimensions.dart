import 'package:material_ui/material_ui.dart';

/// Spacing, radii, sizes and breakpoints. Use these instead of literals.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  /// Horizontal padding of page content.
  static const double page = 20;

  static const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: page);
}

abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

abstract final class AppSizes {
  static const double buttonHeight = 54;
  static const double buttonHeightSmall = 42;
  static const double inputHeight = 54;
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 28;
  static const double avatarSm = 36;
  static const double avatarMd = 48;
  static const double avatarLg = 88;

  /// Minimum touch target (Material accessibility guideline).
  static const double minTouchTarget = 48;

  /// Content width cap so layouts stay readable on tablets and desktops.
  static const double maxContentWidth = 560;
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration searchDebounce = Duration(milliseconds: 350);
}

/// Material 3 window size classes.
enum WindowSize {
  compact,
  medium,
  expanded;

  static WindowSize fromWidth(double width) {
    if (width < 600) return compact;
    if (width < 840) return medium;
    return expanded;
  }
}
