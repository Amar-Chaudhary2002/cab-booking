import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/injection.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/entities/ride.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../../shared/widgets/ride_category_icon.dart';
import '../../domain/entities/ride_page.dart';
import '../bloc/ride_bloc.dart';
import '../cubit/ride_history_cubit.dart';
import '../widgets/ride_widgets.dart';

/// "Rides" tab: the current ride, then completed and cancelled history.
class RideHistoryPage extends StatelessWidget {
  const RideHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your rides'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Completed'),
              Tab(text: 'Cancelled'),
            ],
          ),
        ),
        body: Column(
          children: [
            const _CurrentRideCard(),
            Expanded(
              child: TabBarView(
                children: [
                  for (final filter in RideHistoryFilter.values)
                    BlocProvider(
                      create: (_) =>
                          sl<RideHistoryCubit>(param1: filter)..load(),
                      child: _HistoryList(filter: filter),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentRideCard extends StatelessWidget {
  const _CurrentRideCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RideBloc>().state;
    final ride = state.ride;
    if (!state.hasActiveRide || ride == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      child: AppCard(
        style: AppCardStyle.filled,
        onTap: () => context.goNamed(
          AppRoutes.rideTracking.name,
          pathParameters: {'rideId': ride.id},
        ),
        child: Row(
          children: [
            Icon(ride.category.icon, color: context.colors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current ride', style: context.textTheme.labelMedium),
                  Text(
                    'To ${ride.destination.name}',
                    style: context.textTheme.titleSmall,
                  ),
                ],
              ),
            ),
            RideStatusChip(ride.status),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends StatefulWidget {
  const _HistoryList({required this.filter});

  final RideHistoryFilter filter;

  @override
  State<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<_HistoryList>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cubit = context.read<RideHistoryCubit>();

    return MultiBlocListener(
      listeners: [
        // A ride just ended: refresh so it shows up.
        BlocListener<RideBloc, RideState>(
          listenWhen: (p, c) => !p.isFinished && c.isFinished,
          listener: (_, _) => cubit.load(),
        ),
        BlocListener<RideHistoryCubit, RideHistoryState>(
          listenWhen: (p, c) =>
              c.loadMoreError != null && p.loadMoreError != c.loadMoreError,
          listener: (context, state) => context.showAppSnackBar(
            state.loadMoreError!,
            tone: SnackBarTone.error,
          ),
        ),
      ],
      child: BlocBuilder<RideHistoryCubit, RideHistoryState>(
        builder: (context, state) => switch (state.status) {
          StateStatus.initial || StateStatus.loading => const AppLoading(),
          StateStatus.failure => AppErrorWidget(
            message: state.errorMessage ?? '',
            onRetry: cubit.load,
          ),
          StateStatus.empty => RefreshIndicator(
            onRefresh: cubit.load,
            child: ListView(
              children: [
                const SizedBox(height: 80),
                AppEmptyWidget(
                  icon: widget.filter == RideHistoryFilter.completed
                      ? Icons.route_outlined
                      : Icons.event_busy_outlined,
                  title: widget.filter == RideHistoryFilter.completed
                      ? 'No completed rides yet'
                      : 'No cancelled rides',
                  message: widget.filter == RideHistoryFilter.completed
                      ? 'Your trips will appear here once you ride.'
                      : 'Rides you cancel or that find no driver appear here.',
                ),
              ],
            ),
          ),
          StateStatus.success => RefreshIndicator(
            onRefresh: cubit.load,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 300) cubit.loadMore();
                return false;
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.page),
                itemCount: state.rides.length + (state.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) => index >= state.rides.length
                    ? const Center(child: CircularProgressIndicator())
                    : RideHistoryTile(ride: state.rides[index]),
              ),
            ),
          ),
        },
      ),
    );
  }
}

class RideHistoryTile extends StatelessWidget {
  const RideHistoryTile({required this.ride, super.key});

  final Ride ride;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.pushNamed(
        AppRoutes.rideDetails.name,
        pathParameters: {'rideId': ride.id},
      ),
      child: Row(
        children: [
          Icon(ride.category.icon, size: 32, color: context.colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ride.destination.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall,
                ),
                Text(
                  Formatters.relativeDateTime(ride.requestedAt),
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                RideStatusChip(ride.status),
              ],
            ),
          ),
          Text(
            ride.isCompleted ? Formatters.currency(ride.fare.total) : '—',
            style: context.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}
