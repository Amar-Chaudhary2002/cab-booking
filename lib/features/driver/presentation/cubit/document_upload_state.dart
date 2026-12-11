part of 'document_upload_cubit.dart';

class DocumentUploadState extends Equatable {
  const DocumentUploadState({
    required this.documentType,
    this.file,
    this.status = StateStatus.initial,
    this.failure,
    this.document,
  });

  final DocumentTypeOption documentType;
  final UploadFile? file;
  final StateStatus status;
  final Failure? failure;

  /// The uploaded document (201 response).
  final DriverDocument? document;

  String? get errorMessage => failure?.message;
  bool get isUploading => status.isLoading;
  bool get canSubmit => file != null && !isUploading;

  /// [failure] is cleared unless passed.
  DocumentUploadState copyWith({
    StateStatus? status,
    Failure? failure,
    DriverDocument? document,
  }) => DocumentUploadState(
    documentType: documentType,
    file: file,
    status: status ?? this.status,
    failure: failure,
    document: document ?? this.document,
  );

  @override
  List<Object?> get props => [
    documentType,
    file?.name,
    status,
    failure,
    document,
  ];
}
