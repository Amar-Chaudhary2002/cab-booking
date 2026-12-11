import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../network/api_endpoints.dart';

/// Central, immutable runtime configuration, read from `--dart-define`:
///
/// ```sh
/// flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1 \
///             --dart-define=MAPS_ENABLED=true
/// ```
///
/// Registered in DI as an instance so tests can build the app with any
/// combination of values.
class AppConfig extends Equatable {
  const AppConfig({
    required this.apiBaseUrl,
    required this.mapsEnabled,
    required this.networkLogsEnabled,
    this.mockLatencyEnabled = true,
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    apiBaseUrl: ApiEndpoints.baseUrl,
    mapsEnabled: bool.fromEnvironment('MAPS_ENABLED'),
    // Request/response bodies are printed in debug builds only.
    networkLogsEnabled: kDebugMode,
  );

  final String apiBaseUrl;

  /// `MAPS_ENABLED`: render Google Maps. Requires a platform API key; when
  /// false the built-in fallback map is used instead.
  final bool mapsEnabled;

  final bool networkLogsEnabled;

  /// Artificial latency of the in-app mock backend, used by features whose
  /// real API is not integrated yet. Disabled in tests.
  final bool mockLatencyEnabled;

  @override
  List<Object?> get props => [
    apiBaseUrl,
    mapsEnabled,
    networkLogsEnabled,
    mockLatencyEnabled,
  ];
}
