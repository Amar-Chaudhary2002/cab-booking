import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/app/theme/app_theme.dart';
import 'package:ryvo_passenger/core/config/app_config.dart';
import 'package:ryvo_passenger/core/services/location_service.dart';
import 'package:ryvo_passenger/core/storage/preferences_service.dart';
import 'package:ryvo_passenger/core/storage/secure_storage_service.dart';

import 'fake_http_adapter.dart';
import 'fake_location_service.dart';

export 'fake_location_service.dart';

const testConfig = AppConfig(
  apiBaseUrl: 'https://api.test.example/v1',
  mapsEnabled: false,
  networkLogsEnabled: false,
  mockLatencyEnabled: false,
);

/// Configures the real DI graph with in-memory platform services.
Future<void> setUpTestDependencies({
  AppConfig config = testConfig,
  PreferencesService? preferences,
  FakeHttpAdapter? httpAdapter,
  LocationService? locationService,
}) {
  return configureDependencies(
    config: config,
    overrides: DependencyOverrides(
      preferences: preferences ?? InMemoryPreferencesService(),
      secureStorage: InMemorySecureStorageService(),
      httpClientAdapter: httpAdapter,
      locationService: locationService ?? FakeLocationService(),
    ),
  );
}

extension PumpThemed on WidgetTester {
  /// Pumps [child] inside a themed MaterialApp with [AppConfig] provided.
  Future<void> pumpThemed(
    Widget child, {
    ThemeMode themeMode = ThemeMode.light,
    AppConfig config = testConfig,
  }) {
    return pumpWidget(
      RepositoryProvider<AppConfig>.value(
        value: config,
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: Scaffold(body: child),
        ),
      ),
    );
  }
}
