import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_dimensions.dart';
import '../../core/extensions/context_extensions.dart';

enum AppCardStyle {
  /// Hairline border, no shadow. Default for lists.
  outlined,

  /// Soft shadow, no border. For cards floating over maps.
  elevated,

  /// Tinted fill, no border. For grouped secondary content.
  filled,
}

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.style = AppCardStyle.outlined,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.selected = false,
    this.borderRadius = AppRadius.lgAll,
  });

  final Widget child;
  final AppCardStyle style;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Highlights the card with the primary color, e.g. a chosen ride option.
  final bool selected;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    final background = switch (style) {
      AppCardStyle.filled => scheme.surfaceContainerLow,
      _ => scheme.surfaceContainerLowest,
    };
    final borderColor = selected
        ? scheme.primary
        : style == AppCardStyle.outlined
        ? scheme.outlineVariant
        : Colors.transparent;

    return AnimatedContainer(
      duration: AppDurations.fast,
      decoration: BoxDecoration(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.35)
            : background,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: selected ? 1.6 : 1),
        boxShadow: style == AppCardStyle.elevated
            ? [
                BoxShadow(
                  color: context.semanticColors.shadow,
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
