import '../../../../core/error/failures.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../datasources/onboarding_local_data_source.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  const OnboardingRepositoryImpl(this._local);

  final OnboardingLocalDataSource _local;

  @override
  bool isCompleted() => _local.isCompleted();

  @override
  Future<void> markCompleted() async {
    try {
      await _local.markCompleted();
      return;
    } on Object {
      throw const CacheFailure();
    }
  }
}
