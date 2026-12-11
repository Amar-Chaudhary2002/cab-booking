import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/enums/review_status.dart';
import '../../../../shared/widgets/review_status_chip.dart';
import '../../../driver/domain/entities/driver_options.dart';
import '../cubit/admin_vehicles_cubit.dart';
import '../widgets/review_widgets.dart';

/// Admin tab: activate or deactivate registered vehicles.
class AdminVehiclesPage extends StatelessWidget {
  const AdminVehiclesPage({super.key});

  Future<void> _decide(BuildContext context, int id, bool activate) async {
    final failure = await context.read<AdminVehiclesCubit>().decide(
      id,
      approve: activate,
    );
    if (!context.mounted) return;
    context.showAppSnackBar(
      failure?.message ??
          (activate ? 'Vehicle activated' : 'Vehicle deactivated'),
      tone: failure == null ? SnackBarTone.success : SnackBarTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AdminVehiclesCubit>().state;
    final cubit = context.read<AdminVehiclesCubit>();

    return Column(
      children: [
        ReviewFilterBar<VehicleFilter>(
          values: VehicleFilter.values,
          selected: state.filter,
          labelOf: (f) => f.label,
          onSelected: cubit.filterChanged,
        ),
        Expanded(
          child: ReviewListBody(
            status: state.status,
            errorMessage: state.errorMessage,
            isForbidden: state.failure?.isForbidden ?? false,
            onRefresh: cubit.load,
            emptyTitle: 'No vehicles here',
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final vehicle = state.items[index];
              return ReviewCard(
                leading: Icons.directions_car_outlined,
                title: '${vehicle.title} · ${vehicle.registrationNumber}',
                status: ReviewStatusChip(
                  vehicle.isActive
                      ? ReviewStatus.approved
                      : ReviewStatus.pending,
                  label: vehicle.isActive ? 'Active' : 'Inactive',
                ),
                details: [
                  '${DriverOptions.categoryName(vehicle.categoryId)} · '
                      '${vehicle.color}',
                  'Driver #${vehicle.driverId} · Vehicle #${vehicle.id}',
                  if (vehicle.createdAt != null)
                    'Added ${formatReviewDate(vehicle.createdAt)}',
                ],
                busy: state.processingIds.contains(vehicle.id),
                approveLabel: 'Activate',
                rejectLabel: 'Deactivate',
                onApprove: vehicle.isActive
                    ? null
                    : () => _decide(context, vehicle.id, true),
                onReject: vehicle.isActive
                    ? () => _decide(context, vehicle.id, false)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}
