import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/enums/app_enums.dart';
import '../../../../shared/widgets/app_bottom_sheet.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../domain/entities/app_notification.dart';
import '../cubit/notifications_cubit.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NotificationsCubit>();
    if (cubit.state.status == StateStatus.initial) {
      cubit.load();
    }
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 300) {
      context.read<NotificationsCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _open(AppNotification notification) async {
    unawaited(context.read<NotificationsCubit>().markAsRead(notification.id));
    await AppBottomSheet.show<void>(
      context: context,
      builder: (sheetContext) =>
          _NotificationDetail(notification: notification),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotificationsCubit, NotificationsState>(
      listenWhen: (previous, current) =>
          current.actionError != null &&
          previous.actionError != current.actionError,
      listener: (context, state) =>
          context.showAppSnackBar(state.actionError!, tone: SnackBarTone.error),
      builder: (context, state) {
        final cubit = context.read<NotificationsCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: [
              if (state.unreadCount > 0)
                TextButton(
                  onPressed: cubit.markAllAsRead,
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          body: switch (state.status) {
            StateStatus.initial || StateStatus.loading => const AppLoading(),
            StateStatus.failure => AppErrorWidget(
              message: state.errorMessage ?? '',
              onRetry: cubit.load,
            ),
            StateStatus.empty => RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                children: const [
                  SizedBox(height: 120),
                  AppEmptyWidget(
                    icon: Icons.notifications_none_rounded,
                    title: "You're all caught up",
                    message:
                        'Trip updates, receipts and offers will appear here.',
                  ),
                ],
              ),
            ),
            StateStatus.success => RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, _) => const Divider(indent: 76),
                itemBuilder: (context, index) {
                  if (index >= state.items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final notification = state.items[index];
                  return _NotificationTile(
                    notification: notification,
                    onTap: () => _open(notification),
                  );
                },
              ),
            ),
          },
        );
      },
    );
  }
}

IconData _iconFor(NotificationType type) => switch (type) {
  NotificationType.ride => Icons.directions_car_filled_rounded,
  NotificationType.payment => Icons.account_balance_wallet_rounded,
  NotificationType.promotion => Icons.local_offer_rounded,
  NotificationType.system => Icons.campaign_rounded,
};

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final unread = !notification.isRead;

    return Semantics(
      label: unread ? 'Unread' : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: unread
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _iconFor(notification.type),
                  size: 20,
                  color: unread ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleSmall?.copyWith(
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          Formatters.age(notification.createdAt),
                          style: context.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationDetail extends StatelessWidget {
  const _NotificationDetail({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(_iconFor(notification.type), color: context.colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(
                Formatters.relativeDateTime(notification.createdAt),
                style: context.textTheme.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(notification.title, style: context.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(notification.body, style: context.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            label: 'Done',
            variant: AppButtonVariant.outline,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
