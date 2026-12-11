import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_dimensions.dart';
import '../../core/extensions/context_extensions.dart';
import '../enums/review_status.dart';

/// Small coloured label: Pending (amber), Approved (green), Rejected (red).
class ReviewStatusChip extends StatelessWidget {
  const ReviewStatusChip(this.status, {super.key, this.label});

  final ReviewStatus status;

  /// Overrides the default label (e.g. "Active").
  final String? label;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final (background, foreground, icon) = switch (status) {
      ReviewStatus.pending => (
        semantic.warningContainer,
        semantic.warning,
        Icons.schedule_rounded,
      ),
      ReviewStatus.approved => (
        semantic.successContainer,
        semantic.success,
        Icons.verified_rounded,
      ),
      ReviewStatus.rejected => (
        context.colors.errorContainer,
        context.colors.error,
        Icons.cancel_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label ?? status.label,
            style: context.textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
