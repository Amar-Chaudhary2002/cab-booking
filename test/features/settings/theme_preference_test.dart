import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/core/error/result.dart';
import 'package:ryvo_passenger/core/storage/preferences_service.dart';
import 'package:ryvo_passenger/core/storage/storage_keys.dart';
import 'package:ryvo_passenger/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:ryvo_passenger/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:ryvo_passenger/features/settings/domain/entities/theme_preference.dart';
import 'package:ryvo_passenger/features/settings/domain/repositories/settings_repository.dart';
import 'package:ryvo_passenger/features/settings/domain/usecases/theme_preference_usecases.dart';
import 'package:ryvo_passenger/features/settings/presentation/cubit/theme_cubit.dart';

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _ThrowingPreferences extends InMemoryPreferencesService {
  @override
  Future<void> setString(String key, String value) =>
      Future.error(StateError('disk full'));
}

void main() {
  setUpAll(() => registerFallbackValue(ThemePreference.system));

  group('SettingsRepositoryImpl', () {
    test('defaults to system and reads a stored value', () {
      expect(
        SettingsRepositoryImpl(
          SettingsLocalDataSource(InMemoryPreferencesService()),
        ).getThemePreference(),
        ThemePreference.system,
      );
      expect(
        SettingsRepositoryImpl(
          SettingsLocalDataSource(
            InMemoryPreferencesService({StorageKeys.themePreference: 'dark'}),
          ),
        ).getThemePreference(),
        ThemePreference.dark,
      );
    });

    test('ignores unknown stored values', () {
      final repo = SettingsRepositoryImpl(
        SettingsLocalDataSource(
          InMemoryPreferencesService({StorageKeys.themePreference: 'neon'}),
        ),
      );
      expect(repo.getThemePreference(), ThemePreference.system);
    });

    test('saves and reports storage failures as CacheFailure', () async {
      final prefs = InMemoryPreferencesService();
      final repo = SettingsRepositoryImpl(SettingsLocalDataSource(prefs));

      expect(
        await repo.saveThemePreference(ThemePreference.light),
        const Ok(unit),
      );
      expect(prefs.getString(StorageKeys.themePreference), 'light');

      final failing = SettingsRepositoryImpl(
        SettingsLocalDataSource(_ThrowingPreferences()),
      );
      expect(
        await failing.saveThemePreference(ThemePreference.dark),
        const Err<Unit>(CacheFailure()),
      );
    });
  });

  group('ThemeCubit', () {
    late _MockSettingsRepository repository;

    ThemeCubit build() => ThemeCubit(
      getThemePreference: GetThemePreference(repository),
      saveThemePreference: SaveThemePreference(repository),
    );

    setUp(() {
      repository = _MockSettingsRepository();
      when(() => repository.getThemePreference())
          .thenReturn(ThemePreference.light);
    });

    test('starts with the stored preference', () {
      final cubit = build();
      expect(cubit.state.preference, ThemePreference.light);
      expect(cubit.state.themeMode, ThemeMode.light);
    });

    blocTest<ThemeCubit, ThemeState>(
      'applies and persists a new preference',
      setUp: () =>
          when(() => repository.saveThemePreference(any()))
              .thenAnswer((_) async => const Ok(unit)),
      build: build,
      act: (cubit) => cubit.setPreference(ThemePreference.dark),
      expect: () => [const ThemeState(preference: ThemePreference.dark)],
      verify: (_) =>
          verify(() => repository.saveThemePreference(ThemePreference.dark))
              .called(1),
    );

    blocTest<ThemeCubit, ThemeState>(
      'keeps the choice but surfaces an error when saving fails',
      setUp: () =>
          when(() => repository.saveThemePreference(any()))
              .thenAnswer((_) async => const Err(CacheFailure())),
      build: build,
      act: (cubit) => cubit.setPreference(ThemePreference.dark),
      expect: () => [
        const ThemeState(preference: ThemePreference.dark),
        const ThemeState(
          preference: ThemePreference.dark,
          failure: CacheFailure(),
        ),
      ],
    );

    blocTest<ThemeCubit, ThemeState>(
      'does nothing when the preference is unchanged',
      build: build,
      act: (cubit) => cubit.setPreference(ThemePreference.light),
      expect: () => <ThemeState>[],
      verify: (_) => verifyNever(() => repository.saveThemePreference(any())),
    );
  });
}
