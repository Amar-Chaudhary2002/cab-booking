import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';

extension AppContextX on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  WindowSize get windowSize =>
      WindowSize.fromWidth(MediaQuery.sizeOf(this).width);

  void hideKeyboard() => FocusScope.of(this).unfocus();
}

enum SnackBarTone { neutral, success, error }

extension AppSnackBarX on BuildContext {
  /// Replaces any visible snackbar so messages never queue up.
  void showAppSnackBar(
    String message, {
    SnackBarTone tone = SnackBarTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final scheme = colors;
    final background = switch (tone) {
      SnackBarTone.neutral => scheme.inverseSurface,
      SnackBarTone.success => semanticColors.success,
      SnackBarTone.error => scheme.error,
    };
    final foreground = switch (tone) {
      SnackBarTone.neutral => scheme.onInverseSurface,
      SnackBarTone.success => semanticColors.onSuccess,
      SnackBarTone.error => scheme.onError,
    };

    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: background,
          content: Text(message, style: TextStyle(color: foreground)),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: foreground,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }
}
