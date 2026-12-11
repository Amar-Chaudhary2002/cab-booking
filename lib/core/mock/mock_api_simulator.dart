import 'dart:async';
import 'dart:math';

import '../network/api_exception.dart';

/// Transport faults the mock backend can inject.
enum MockFault { network, timeout, server, unauthorized }

/// Makes in-process mock data sources behave like a REST API: realistic
/// latency plus injectable transport failures, throwing exactly the same
/// [ApiException] types as the real API client.
///
/// Business errors (validation, not found, conflicts) are thrown by each mock
/// data source itself, because they depend on the request.
class MockApiSimulator {
  MockApiSimulator({
    required this.latencyEnabled,
    this.minLatency = const Duration(milliseconds: 350),
    this.maxLatency = const Duration(milliseconds: 1100),
    this.randomFailureRate = 0,
    Random? random,
  }) : assert(randomFailureRate >= 0 && randomFailureRate <= 1),
       _random = random ?? Random();

  final bool latencyEnabled;
  final Duration minLatency;
  final Duration maxLatency;

  /// Probability (0..1) that any call fails with a random [MockFault].
  /// Zero by default so the app is usable; raise it to exercise error states.
  double randomFailureRate;

  final Random _random;
  final List<MockFault> _queuedFaults = [];

  /// Forces the next [count] calls to fail with [fault]. Used by tests and
  /// the developer tools to demonstrate error states on demand.
  void failNext(MockFault fault, {int count = 1}) {
    _queuedFaults.addAll(List.filled(count, fault));
  }

  void clearFaults() => _queuedFaults.clear();

  /// Executes [handler] as if it were a network round trip.
  Future<T> call<T>(FutureOr<T> Function() handler, {Duration? latency}) async {
    if (latencyEnabled) {
      await Future<void>.delayed(latency ?? _randomLatency());
    }

    final fault = _nextFault();
    if (fault != null) throw _exceptionFor(fault);

    return await handler();
  }

  Duration _randomLatency() {
    final spread = maxLatency.inMilliseconds - minLatency.inMilliseconds;
    final extra = spread <= 0 ? 0 : _random.nextInt(spread);
    return Duration(milliseconds: minLatency.inMilliseconds + extra);
  }

  MockFault? _nextFault() {
    if (_queuedFaults.isNotEmpty) return _queuedFaults.removeAt(0);
    if (randomFailureRate > 0 && _random.nextDouble() < randomFailureRate) {
      return MockFault.values[_random.nextInt(MockFault.values.length)];
    }
    return null;
  }

  ApiException _exceptionFor(MockFault fault) => switch (fault) {
    MockFault.network => const NoConnectionException(),
    MockFault.timeout => const RequestTimeoutException(),
    MockFault.server => const ServerException(),
    MockFault.unauthorized => const UnauthorizedException(),
  };
}
