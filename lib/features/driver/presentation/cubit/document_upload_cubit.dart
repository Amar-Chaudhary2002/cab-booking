import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../data/models/driver_requests.dart';
import '../../domain/entities/driver_options.dart';
import '../../domain/repositories/driver_repository.dart';

part 'document_upload_state.dart';

class DocumentUploadCubit extends Cubit<DocumentUploadState> {
  DocumentUploadCubit(this._repository, {DocumentTypeOption? initialType})
    : super(
        DocumentUploadState(
          documentType: initialType ?? DriverOptions.documentTypes.first,
        ),
      );

  final DriverRepository _repository;

  void typeChanged(DocumentTypeOption type) =>
      emit(DocumentUploadState(documentType: type, file: state.file));

  void fileChanged(UploadFile file) =>
      emit(DocumentUploadState(documentType: state.documentType, file: file));

  Future<void> submit() async {
    final file = state.file;
    if (file == null || state.isUploading) return;
    emit(state.copyWith(status: StateStatus.loading));

    final result = await _repository.uploadDocument(
      documentType: state.documentType.value,
      file: file,
    );

    emit(
      result.fold(
        // 401 is renewed by the interceptor; 403 = not a driver account;
        // 413/422 = file or type rejected. All shown as a message.
        (failure) =>
            state.copyWith(status: StateStatus.failure, failure: failure),
        (document) =>
            state.copyWith(status: StateStatus.success, document: document),
      ),
    );
  }
}
