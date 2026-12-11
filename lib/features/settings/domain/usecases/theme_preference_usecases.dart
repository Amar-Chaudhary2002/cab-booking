import '../../../../core/usecase/usecase.dart';
import '../entities/theme_preference.dart';
import '../repositories/settings_repository.dart';

class GetThemePreference {
  const GetThemePreference(this._repository);

  final SettingsRepository _repository;

  ThemePreference call() => _repository.getThemePreference();
}

class SaveThemePreference implements UseCase<void, ThemePreference> {
  const SaveThemePreference(this._repository);

  final SettingsRepository _repository;

  @override
  Future<void> call(ThemePreference preference) =>
      _repository.saveThemePreference(preference);
}
