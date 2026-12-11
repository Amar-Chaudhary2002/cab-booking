/// Every persisted key in one place to avoid collisions.
abstract final class StorageKeys {
  // Secure storage
  static const String accessToken = 'auth.access_token';
  static const String refreshToken = 'auth.refresh_token';
  static const String cachedUser = 'auth.cached_user';

  // Preferences
  static const String onboardingCompleted = 'app.onboarding_completed';
  static const String themePreference = 'settings.theme';
  static const String languageCode = 'settings.language';
  static const String notificationPreferences = 'settings.notifications';

  /// Prefix for the mock backend's persisted tables.
  static const String mockDatabasePrefix = 'mock_db.';
}
