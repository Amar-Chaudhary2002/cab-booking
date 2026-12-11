import '../../../../core/storage/preferences_service.dart';
import '../../../../core/storage/storage_keys.dart';

class OnboardingLocalDataSource {
  const OnboardingLocalDataSource(this._preferences);

  final PreferencesService _preferences;

  bool isCompleted() =>
      _preferences.getBool(StorageKeys.onboardingCompleted) ?? false;

  Future<void> markCompleted() =>
      _preferences.setBool(StorageKeys.onboardingCompleted, true);
}
