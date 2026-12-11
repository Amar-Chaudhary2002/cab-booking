import 'package:get_it/get_it.dart';

import '../../../core/storage/preferences_service.dart';
import '../../../features/onboarding/data/datasources/onboarding_local_data_source.dart';
import '../../../features/onboarding/data/repositories/onboarding_repository_impl.dart';
import '../../../features/onboarding/domain/repositories/onboarding_repository.dart';
import '../../../features/onboarding/domain/usecases/onboarding_usecases.dart';
import '../../../features/onboarding/presentation/cubit/onboarding_cubit.dart';

void registerOnboardingModule(GetIt sl) {
  sl
    ..registerLazySingleton(
      () => OnboardingLocalDataSource(sl<PreferencesService>()),
    )
    ..registerLazySingleton<OnboardingRepository>(
      () => OnboardingRepositoryImpl(sl<OnboardingLocalDataSource>()),
    )
    ..registerLazySingleton(
      () => IsOnboardingCompleted(sl<OnboardingRepository>()),
    )
    ..registerLazySingleton(
      () => CompleteOnboarding(sl<OnboardingRepository>()),
    )
    ..registerFactory(
      () => OnboardingCubit(completeOnboarding: sl<CompleteOnboarding>()),
    );
}
