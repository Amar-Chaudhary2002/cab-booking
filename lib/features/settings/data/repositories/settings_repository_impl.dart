import 'dart:developer' as developer;

import '../../../../core/error/failures.dart';
import '../../domain/entities/theme_preference.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_data_source.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._local);

  final SettingsLocalDataSource _local;

  @override
  ThemePreference getThemePreference() {
    final stored = _local.readThemePreference();
    return ThemePreference.values.firstWhere(
      (value) => value.name == stored,
      orElse: () => ThemePreference.system,
    );
  }

  @override
  Future<void> saveThemePreference(ThemePreference preference) async {
    try {
      await _local.writeThemePreference(preference.name);
      return;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to save theme',
        name: 'SettingsRepository',
        error: e,
        stackTrace: stackTrace,
      );
      throw const CacheFailure();
    }
  }
}
