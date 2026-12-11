import 'package:get_it/get_it.dart';

import '../../../core/storage/preferences_service.dart';
import '../../../features/settings/data/datasources/settings_local_data_source.dart';
import '../../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../../features/settings/domain/repositories/settings_repository.dart';
import '../../../features/settings/domain/usecases/theme_preference_usecases.dart';
import '../../../features/settings/presentation/cubit/theme_cubit.dart';

void registerSettingsModule(GetIt sl) {
  sl
    ..registerLazySingleton(
      () => SettingsLocalDataSource(sl<PreferencesService>()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl<SettingsLocalDataSource>()),
    )
    ..registerLazySingleton(() => GetThemePreference(sl<SettingsRepository>()))
    ..registerLazySingleton(() => SaveThemePreference(sl<SettingsRepository>()))
    // App-wide, lives as long as the app.
    ..registerLazySingleton(
      () => ThemeCubit(
        getThemePreference: sl<GetThemePreference>(),
        saveThemePreference: sl<SaveThemePreference>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
}
