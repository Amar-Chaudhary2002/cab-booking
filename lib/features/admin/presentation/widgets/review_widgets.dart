import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_state_views.dart';

/// Horizontal filter chips above an admin list.
class ReviewFilterBar<T> extends StatelessWidget {
  const ReviewFilterBar({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          for (final value in values)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: ChoiceChip(
                label: Text(labelOf(value)),
                selected: value == selected,
                onSelected: (_) => onSelected(value),
              ),
            ),
        ],
      ),
    );
  }
}

/// Loading / error / empty / list body shared by the admin tabs, driven by
/// [StateStatus].
class ReviewListBody extends StatelessWidget {
  const ReviewListBody({
    required this.status,
    required this.itemCount,
    required this.itemBuilder,
    required this.onRefresh,
    required this.emptyTitle,
    super.key,
    this.errorMessage,
    this.isForbidden = false,
  });

  final StateStatus status;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Future<void> Function() onRefresh;
  final String emptyTitle;
  final String? errorMessage;

  /// 403: the account is not an admin; retrying will not help.
  final bool isForbidden;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      StateStatus.initial || StateStatus.loading => const AppLoading(),
      StateStatus.failure => AppErrorWidget(
        title: isForbidden ? 'Admins only' : "Couldn't load the list",
        message: errorMessage ?? '',
        icon: isForbidden
            ? Icons.lock_outline_rounded
            : Icons.cloud_off_rounded,
        onRetry: isForbidden ? null : onRefresh,
      ),
      StateStatus.empty => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: AppSpacing.xxl),
            AppEmptyWidget(title: emptyTitle),
          ],
        ),
      ),
      StateStatus.success => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: itemBuilder,
        ),
      ),
    };
  }
}

/// One item to review: title, details, status and approve/reject buttons.
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    required this.title,
    required this.details,
    required this.status,
    super.key,
    this.leading,
    this.onApprove,
    this.onReject,
    this.approveLabel = 'Approve',
    this.rejectLabel = 'Reject',
    this.busy = false,
  });

  final String title;
  final List<String> details;
  final Widget status;
  final IconData? leading;

  /// Null hides the button (e.g. already approved).
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final String approveLabel;
  final String rejectLabel;

  /// A decision for this item is in flight.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (leading != null) ...[
                Icon(leading, color: context.colors.primary),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(title, style: context.textTheme.titleMedium),
              ),
              status,
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final line in details)
            Text(line, style: context.textTheme.bodySmall),
          if (onApprove != null || onReject != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (onReject != null)
                  Expanded(
                    child: AppButton(
                      label: rejectLabel,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.small,
                      onPressed: busy ? null : onReject,
                    ),
                  ),
                if (onReject != null && onApprove != null)
                  const SizedBox(width: AppSpacing.md),
                if (onApprove != null)
                  Expanded(
                    child: AppButton(
                      label: approveLabel,
                      size: AppButtonSize.small,
                      isLoading: busy,
                      onPressed: onApprove,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String formatReviewDate(DateTime? date) =>
    date == null ? '' : DateFormat('d MMM yyyy, h:mm a').format(date.toLocal());
