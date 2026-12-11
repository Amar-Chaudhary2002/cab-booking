import 'dart:math';

/// Knobs for the simulated ride backend. Tests use them for determinism;
/// the app uses the defaults.
class MockRideControls {
  MockRideControls({
    DateTime Function()? now,
    this.speed = 1,
    this.noDriverChance = 0.15,
    Random? random,
  }) : now = now ?? DateTime.now,
       random = random ?? Random();

  /// Server clock. Every timeline computation reads it.
  DateTime Function() now;

  /// Simulation speed multiplier (2 = everything happens twice as fast).
  double speed;

  /// Probability that a ride request finds no driver, so the retry path can
  /// be seen in the demo.
  double noDriverChance;

  Random random;

  bool _forceNoDriver = false;

  /// The next request will find no driver, whatever [noDriverChance] says.
  void forceNoDriverNext() => _forceNoDriver = true;

  /// Decides whether a new request finds no driver.
  bool rollNoDriver() {
    if (_forceNoDriver) {
      _forceNoDriver = false;
      return true;
    }
    return random.nextDouble() < noDriverChance;
  }
}
