import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_dimensions.dart';

enum AppButtonVariant { primary, secondary, outline, text, danger }

enum AppButtonSize { regular, small }

/// The one button used across the app.
///
/// While [isLoading] is true the button shows a spinner, ignores taps and
/// keeps its size, so layouts never jump.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.regular,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.semanticLabel,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final height = size == AppButtonSize.regular
        ? AppSizes.buttonHeight
        : AppSizes.buttonHeightSmall;
    final minimumSize = Size(expanded ? double.infinity : 64, height);
    final callback = isLoading ? null : onPressed;

    final foreground = switch (variant) {
      AppButtonVariant.primary => scheme.onPrimary,
      AppButtonVariant.secondary => scheme.onSecondaryContainer,
      AppButtonVariant.danger => scheme.onError,
      AppButtonVariant.outline => scheme.onSurface,
      AppButtonVariant.text => scheme.primary,
    };

    final child = AnimatedSwitcher(
      duration: AppDurations.fast,
      child: isLoading
          ? SizedBox.square(
              key: const ValueKey('loading'),
              dimension: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: foreground,
              ),
            )
          : Row(
              key: const ValueKey('content'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppSizes.iconSm),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    );

    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: callback,
        style: FilledButton.styleFrom(minimumSize: minimumSize),
        child: child,
      ),
      AppButtonVariant.secondary => FilledButton.tonal(
        onPressed: callback,
        style: FilledButton.styleFrom(
          minimumSize: minimumSize,
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
        ),
        child: child,
      ),
      AppButtonVariant.danger => FilledButton(
        onPressed: callback,
        style: FilledButton.styleFrom(
          minimumSize: minimumSize,
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
        ),
        child: child,
      ),
      AppButtonVariant.outline => OutlinedButton(
        onPressed: callback,
        style: OutlinedButton.styleFrom(minimumSize: minimumSize),
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: callback,
        style: TextButton.styleFrom(minimumSize: minimumSize),
        child: child,
      ),
    };

    return Semantics(
      button: true,
      label: semanticLabel,
      enabled: callback != null,
      excludeSemantics: semanticLabel != null,
      child: button,
    );
  }
}
