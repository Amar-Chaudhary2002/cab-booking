import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/enums/review_status.dart';
import '../../../../shared/widgets/review_status_chip.dart';
import '../cubit/admin_drivers_cubit.dart';
import '../widgets/review_widgets.dart';

/// Admin tab: approve or reject driver accounts.
class AdminDriversPage extends StatelessWidget {
  const AdminDriversPage({super.key});

  Future<void> _decide(BuildContext context, int id, bool approve) async {
    final failure = await context.read<AdminDriversCubit>().decide(
      id,
      approve: approve,
    );
    if (!context.mounted) return;
    context.showAppSnackBar(
      failure?.message ?? (approve ? 'Driver approved' : 'Driver rejected'),
      tone: failure == null ? SnackBarTone.success : SnackBarTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AdminDriversCubit>().state;
    final cubit = context.read<AdminDriversCubit>();

    return Column(
      children: [
        ReviewFilterBar<ReviewStatus>(
          values: ReviewStatus.values,
          selected: state.filter,
          labelOf: (s) => s.label,
          onSelected: cubit.filterChanged,
        ),
        Expanded(
          child: ReviewListBody(
            status: state.status,
            errorMessage: state.errorMessage,
            isForbidden: state.failure?.isForbidden ?? false,
            onRefresh: cubit.load,
            emptyTitle: 'No ${state.filter.label.toLowerCase()} drivers',
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final driver = state.items[index];
              final status = driver.approvalStatus;
              return ReviewCard(
                leading: Icons.badge_outlined,
                title: 'Driver #${driver.id}',
                status: ReviewStatusChip(status),
                details: [
                  'Licence: ${driver.licenseNumber}',
                  'User ID: ${driver.userId}',
                  if (driver.createdAt != null)
                    'Registered ${formatReviewDate(driver.createdAt)}',
                  if (driver.isOnline) 'Online now',
                ],
                busy: state.processingIds.contains(driver.id),
                onApprove: status == ReviewStatus.approved
                    ? null
                    : () => _decide(context, driver.id, true),
                onReject: status == ReviewStatus.rejected
                    ? null
                    : () => _decide(context, driver.id, false),
              );
            },
          ),
        ),
      ],
    );
  }
}
