import 'package:get_it/get_it.dart';

import '../../../core/config/app_config.dart';
import '../../../core/mock/mock_api_simulator.dart';
import '../../../core/mock/mock_commerce_server.dart';
import '../../../core/mock/mock_database.dart';
import '../../../core/mock/mock_ride_controls.dart';
import '../../../core/mock/mock_ride_server.dart';
import '../../../core/mock/mock_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/session_events.dart';
import '../../../core/storage/preferences_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/storage/token_storage.dart';
import '../injection.dart';

void registerCoreModule(
  GetIt sl, {
  required AppConfig config,
  required PreferencesService preferences,
  required DependencyOverrides overrides,
}) {
  sl
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<PreferencesService>(preferences)
    ..registerLazySingleton<SecureStorageService>(
      () => overrides.secureStorage ?? const FlutterSecureStorageService(),
    )
    ..registerLazySingleton<TokenStorage>(
      () => TokenStorage(sl<SecureStorageService>()),
    )
    ..registerLazySingleton<SessionEvents>(
      SessionEvents.new,
      dispose: (events) => events.dispose(),
    )
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(
        baseUrl: config.apiBaseUrl,
        enableLogs: config.networkLogsEnabled,
        httpClientAdapter: overrides.httpClientAdapter,
        interceptors: (bareDio) => [
          AuthInterceptor(
            tokenStorage: sl<TokenStorage>(),
            sessionEvents: sl<SessionEvents>(),
            bareDio: bareDio,
          ),
        ],
      ),
      dispose: (client) => client.close(),
    )
    ..registerLazySingleton<LocationService>(
      () => overrides.locationService ?? const GeolocatorLocationService(),
    )
    // In-app mock backend for features whose real API is not integrated yet.
    ..registerLazySingleton(() => MockSession(sl<TokenStorage>()))
    ..registerLazySingleton<MockDatabase>(
      () => MockDatabase(persistence: sl<PreferencesService>()),
    )
    ..registerLazySingleton<MockApiSimulator>(
      () => MockApiSimulator(latencyEnabled: config.mockLatencyEnabled),
    )
    ..registerLazySingleton<MockRideControls>(MockRideControls.new)
    ..registerLazySingleton<MockCommerceServer>(
      () => MockCommerceServer(
        database: sl<MockDatabase>(),
        controls: sl<MockRideControls>(),
      ),
    )
    ..registerLazySingleton<MockRideServer>(
      () => MockRideServer(
        database: sl<MockDatabase>(),
        controls: sl<MockRideControls>(),
        commerce: sl<MockCommerceServer>(),
      ),
    );
}
