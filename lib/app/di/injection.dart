import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../core/config/app_config.dart';
import '../../core/services/location_service.dart';
import '../../core/storage/preferences_service.dart';
import '../../core/storage/secure_storage_service.dart';
import 'modules/admin_module.dart';
import 'modules/auth_module.dart';
import 'modules/core_module.dart';
import 'modules/driver_module.dart';
import 'modules/location_module.dart';
import 'modules/notifications_module.dart';
import 'modules/onboarding_module.dart';
import 'modules/payments_module.dart';
import 'modules/ride_module.dart';
import 'modules/settings_module.dart';

/// Global service locator. Only the composition root (DI modules, `main`,
/// route builders that create Blocs) resolves from it; classes receive their
/// dependencies through constructors.
final GetIt sl = GetIt.instance;

/// Replacements for platform-bound services, used by tests.
class DependencyOverrides {
  const DependencyOverrides({
    this.preferences,
    this.secureStorage,
    this.locationService,
    this.httpClientAdapter,
  });

  final PreferencesService? preferences;
  final SecureStorageService? secureStorage;
  final LocationService? locationService;
  final HttpClientAdapter? httpClientAdapter;
}

Future<void> configureDependencies({
  required AppConfig config,
  DependencyOverrides overrides = const DependencyOverrides(),
}) async {
  await sl.reset();

  final preferences =
      overrides.preferences ?? await SharedPreferencesService.create();

  registerCoreModule(
    sl,
    config: config,
    preferences: preferences,
    overrides: overrides,
  );
  registerSettingsModule(sl);
  registerOnboardingModule(sl);
  registerAuthModule(sl);
  registerDriverModule(sl);
  registerAdminModule(sl);
  registerLocationModule(sl);
  registerNotificationsModule(sl);
  registerPaymentsModule(sl);
  registerRideModule(sl);
}
