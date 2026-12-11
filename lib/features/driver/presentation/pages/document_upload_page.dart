import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../data/models/driver_requests.dart';
import '../../domain/entities/driver_options.dart';
import '../cubit/document_upload_cubit.dart';
import '../cubit/driver_dashboard_cubit.dart';

class DocumentUploadPage extends StatelessWidget {
  const DocumentUploadPage({super.key});

  static const _extensions = ['jpg', 'jpeg', 'png', 'pdf'];

  Future<void> _pick(BuildContext context) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _extensions,
    );
    if (picked == null || !context.mounted) return;
    final path = picked.path;
    final file = UploadFile(
      name: picked.name,
      path: path,
      bytes: path == null ? await picked.readAsBytes() : null,
    );
    if (context.mounted) context.read<DocumentUploadCubit>().fileChanged(file);
  }

  void _onStateChanged(BuildContext context, DocumentUploadState state) {
    switch (state.status) {
      case StateStatus.success:
        // 201 Created.
        context.read<DriverDashboardCubit>().documentUploaded(state.document!);
        context.showAppSnackBar(
          '${state.documentType.label} uploaded for review',
          tone: SnackBarTone.success,
        );
        context.pop();
      case StateStatus.failure:
        context.showAppSnackBar(
          state.failure?.isForbidden ?? false
              ? 'Only driver accounts can upload documents.'
              : state.errorMessage!,
          tone: SnackBarTone.error,
        );
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DocumentUploadCubit, DocumentUploadState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final cubit = context.read<DocumentUploadCubit>();
        final uploading = state.isUploading;

        return Scaffold(
          appBar: AppBar(title: const Text('Upload document')),
          body: ListView(
            padding: AppSpacing.pagePadding,
            children: [
              DropdownButtonFormField<DocumentTypeOption>(
                initialValue: state.documentType,
                decoration: const InputDecoration(labelText: 'Document type'),
                items: [
                  for (final type in DriverOptions.documentTypes)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: uploading
                    ? null
                    : (type) => type == null ? null : cubit.typeChanged(type),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                onTap: uploading ? null : () => _pick(context),
                child: Row(
                  children: [
                    Icon(
                      state.file == null
                          ? Icons.add_photo_alternate_outlined
                          : Icons.insert_drive_file_rounded,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.file?.name ?? 'Choose a file',
                            style: context.textTheme.titleSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            state.file == null
                                ? 'Photo or PDF (JPG, PNG, PDF)'
                                : 'Tap to choose another file',
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: AppSpacing.pagePadding,
              child: AppButton(
                label: 'Upload',
                isLoading: uploading,
                onPressed: state.canSubmit ? cubit.submit : null,
              ),
            ),
          ),
        );
      },
    );
  }
}
