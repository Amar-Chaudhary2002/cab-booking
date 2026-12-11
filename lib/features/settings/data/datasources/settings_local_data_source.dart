import '../../../../core/storage/preferences_service.dart';
import '../../../../core/storage/storage_keys.dart';

/// Device-local settings. Settings never go to the backend, so there is no
/// mock/remote pair for this data source.
class SettingsLocalDataSource {
  const SettingsLocalDataSource(this._preferences);

  final PreferencesService _preferences;

  String? readThemePreference() =>
      _preferences.getString(StorageKeys.themePreference);

  Future<void> writeThemePreference(String value) =>
      _preferences.setString(StorageKeys.themePreference, value);
}
