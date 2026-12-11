import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/enums/review_status.dart';
import '../../../../shared/widgets/app_avatar.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/review_status_chip.dart';
import '../../../authentication/presentation/cubit/auth_session_cubit.dart';
import '../../../authentication/presentation/widgets/logout_button.dart';
import '../../domain/entities/driver_options.dart';
import '../cubit/driver_dashboard_cubit.dart';

/// Driver section home: account review checklist (documents and vehicle).
class DriverHomePage extends StatelessWidget {
  const DriverHomePage({super.key});

  void _upload(BuildContext context, DocumentTypeOption type) =>
      context.pushNamed(
        AppRoutes.driverDocumentUpload.name,
        queryParameters: {'type': type.value},
      );

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthSessionCubit c) => c.state.user);
    final dashboard = context.watch<DriverDashboardCubit>().state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver'),
        actions: const [LogoutButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          AppCard(
            child: Row(
              children: [
                AppAvatar(name: user?.fullName ?? 'Driver', size: 56),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? '',
                        style: context.textTheme.titleLarge,
                      ),
                      Text(
                        user?.phone ?? '',
                        style: context.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            style: AppCardStyle.filled,
            child: Row(
              children: [
                Icon(Icons.fact_check_outlined, color: context.colors.primary),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: Text(
                    'Upload your documents and register your vehicle. An '
                    'admin reviews them before you can go online.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Documents', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final type in DriverOptions.documentTypes)
            _DocumentRow(
              type: type,
              status: dashboard.documents
                  .where((d) => d.documentType == type.value)
                  .map((d) => d.verificationStatus)
                  .firstOrNull,
              onUpload: () => _upload(context, type),
            ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text('Vehicle', style: context.textTheme.titleMedium),
              ),
              if (dashboard.vehicles.isNotEmpty)
                TextButton.icon(
                  onPressed: () =>
                      context.pushNamed(AppRoutes.driverVehicleRegister.name),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (dashboard.vehicles.isEmpty)
            AppButton(
              label: 'Register your vehicle',
              icon: Icons.directions_car_outlined,
              variant: AppButtonVariant.outline,
              onPressed: () =>
                  context.pushNamed(AppRoutes.driverVehicleRegister.name),
            )
          else
            for (final vehicle in dashboard.vehicles)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.directions_car_rounded),
                title: Text(vehicle.title),
                subtitle: Text(
                  '${vehicle.registrationNumber} · ${vehicle.color} · '
                  '${DriverOptions.categoryName(vehicle.categoryId)}',
                ),
                trailing: ReviewStatusChip(
                  vehicle.isActive
                      ? ReviewStatus.approved
                      : ReviewStatus.pending,
                  label: vehicle.isActive ? 'Active' : 'In review',
                ),
              ),
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.type,
    required this.status,
    required this.onUpload,
  });

  final DocumentTypeOption type;

  /// Null when not uploaded in this session.
  final ReviewStatus? status;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        status == null ? Icons.upload_file_outlined : Icons.description_rounded,
      ),
      title: Text(type.label),
      trailing: status == null
          ? TextButton(onPressed: onUpload, child: const Text('Upload'))
          : ReviewStatusChip(status!),
      onTap: onUpload,
    );
  }
}
