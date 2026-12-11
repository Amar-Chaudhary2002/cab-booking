import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/session_events.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/storage/token_storage.dart';
import '../../../features/authentication/data/datasources/auth_local_data_source.dart';
import '../../../features/authentication/data/datasources/auth_remote_data_source.dart';
import '../../../features/authentication/data/repositories/auth_repository_impl.dart';
import '../../../features/authentication/domain/repositories/auth_repository.dart';
import '../../../features/authentication/presentation/cubit/auth_session_cubit.dart';
import '../../../features/authentication/presentation/cubit/login_cubit.dart';
import '../../../features/authentication/presentation/cubit/register_cubit.dart';
import '../../../features/onboarding/domain/usecases/onboarding_usecases.dart';
import '../../../features/splash/presentation/cubit/splash_cubit.dart';

void registerAuthModule(GetIt sl) {
  sl
    ..registerLazySingleton(() => AuthRemoteDataSource(sl<ApiClient>()))
    ..registerLazySingleton(
      () => AuthLocalDataSource(
        tokenStorage: sl<TokenStorage>(),
        secureStorage: sl<SecureStorageService>(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remote: sl<AuthRemoteDataSource>(),
        local: sl<AuthLocalDataSource>(),
      ),
    )
    // App-wide: the router guard and every session-aware screen read it.
    ..registerLazySingleton(
      () => AuthSessionCubit(
        repository: sl<AuthRepository>(),
        sessionEvents: sl<SessionEvents>().stream,
      ),
      dispose: (cubit) => cubit.close(),
    )
    // Screen-scoped: a fresh instance per route visit.
    ..registerFactory(
      () => SplashCubit(
        authRepository: sl<AuthRepository>(),
        isOnboardingCompleted: sl<IsOnboardingCompleted>(),
      ),
    )
    ..registerFactory(() => LoginCubit(sl<AuthRepository>()))
    ..registerFactory(() => RegisterCubit(sl<AuthRepository>()));
}
