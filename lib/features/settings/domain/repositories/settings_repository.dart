import '../entities/theme_preference.dart';

abstract interface class SettingsRepository {
  /// Synchronous: settings are cached in memory at start-up so the first
  /// frame already uses the right theme.
  ThemePreference getThemePreference();

  Future<void> saveThemePreference(ThemePreference preference);
}
