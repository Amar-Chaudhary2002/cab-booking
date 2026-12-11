import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/state/state_status.dart';
import '../../../../shared/entities/driver_document.dart';
import '../../../../shared/enums/review_status.dart';
import '../../domain/repositories/admin_repository.dart';

part 'admin_documents_state.dart';

/// Uploaded driver documents to verify.
class AdminDocumentsCubit extends Cubit<AdminDocumentsState> {
  AdminDocumentsCubit(this._repository) : super(const AdminDocumentsState());

  final AdminRepository _repository;

  /// Loads the list for the current filter.
  Future<void> load() async {
    emit(state.copyWith(status: StateStatus.loading));
    final result = await _repository.getDocuments(state.filter);
    emit(
      result.fold(
        // 403 = the signed-in user is not an admin.
        (failure) =>
            state.copyWith(status: StateStatus.failure, failure: failure),
        (items) => state.copyWith(
          status: items.isEmpty ? StateStatus.empty : StateStatus.success,
          items: items,
        ),
      ),
    );
  }

  Future<void> filterChanged(ReviewStatus filter) async {
    if (filter == state.filter && state.status.hasLoaded) return;
    emit(state.copyWith(filter: filter, items: const []));
    await load();
  }

  /// Approves or rejects one item (200 OK). The item leaves the list when it
  /// no longer matches the filter. Returns the failure, if any, for a
  /// snackbar.
  Future<Failure?> decide(int id, {required bool approve}) async {
    if (state.processingIds.contains(id)) return null;
    emit(state.copyWith(processingIds: {...state.processingIds, id}));

    final result = await _repository.setDocumentVerification(
      id,
      approved: approve,
    );
    final processing = {...state.processingIds}..remove(id);

    final updated = result.valueOrNull;
    if (updated == null) {
      emit(state.copyWith(processingIds: processing));
      return result.failureOrNull;
    }

    final items = [
      for (final item in state.items)
        if (item.id != id)
          item
        else if (updated.verificationStatus == state.filter)
          updated,
    ];
    emit(
      state.copyWith(
        items: items,
        processingIds: processing,
        status: items.isEmpty ? StateStatus.empty : StateStatus.success,
      ),
    );
    return null;
  }
}
