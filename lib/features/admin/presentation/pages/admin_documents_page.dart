import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/enums/review_status.dart';
import '../../../../shared/widgets/review_status_chip.dart';
import '../cubit/admin_documents_cubit.dart';
import '../widgets/review_widgets.dart';

/// Admin tab: verify uploaded driver documents.
class AdminDocumentsPage extends StatelessWidget {
  const AdminDocumentsPage({super.key});

  Future<void> _decide(BuildContext context, int id, bool approve) async {
    final failure = await context.read<AdminDocumentsCubit>().decide(
      id,
      approve: approve,
    );
    if (!context.mounted) return;
    context.showAppSnackBar(
      failure?.message ?? (approve ? 'Document approved' : 'Document rejected'),
      tone: failure == null ? SnackBarTone.success : SnackBarTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AdminDocumentsCubit>().state;
    final cubit = context.read<AdminDocumentsCubit>();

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
            emptyTitle: 'No ${state.filter.label.toLowerCase()} documents',
            itemCount: state.items.length,
            itemBuilder: (context, index) {
              final document = state.items[index];
              final status = document.verificationStatus;
              return ReviewCard(
                leading: Icons.description_outlined,
                title: document.documentLabel,
                status: ReviewStatusChip(status),
                details: [
                  'Driver #${document.driverId} · Document #${document.id}',
                  if (document.uploadedAt != null)
                    'Uploaded ${formatReviewDate(document.uploadedAt)}',
                ],
                busy: state.processingIds.contains(document.id),
                onApprove: status == ReviewStatus.approved
                    ? null
                    : () => _decide(context, document.id, true),
                onReject: status == ReviewStatus.rejected
                    ? null
                    : () => _decide(context, document.id, false),
              );
            },
          ),
        ),
      ],
    );
  }
}
