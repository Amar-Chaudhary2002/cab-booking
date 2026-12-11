import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/mock/mock_database.dart';
import 'package:ryvo_passenger/core/network/api_exception.dart';
import 'package:ryvo_passenger/core/storage/preferences_service.dart';

void main() {
  group('MockApiSimulator', () {
    test('returns the handler result', () async {
      final simulator = MockApiSimulator(latencyEnabled: false);
      expect(await simulator(() => 'pong'), 'pong');
    });

    test('queued faults throw the same exceptions as the real API', () async {
      final simulator = MockApiSimulator(latencyEnabled: false)
        ..failNext(MockFault.network)
        ..failNext(MockFault.timeout)
        ..failNext(MockFault.server)
        ..failNext(MockFault.unauthorized);

      await expectLater(
        simulator(() => 1),
        throwsA(isA<NoConnectionException>()),
      );
      await expectLater(
        simulator(() => 1),
        throwsA(isA<RequestTimeoutException>()),
      );
      await expectLater(simulator(() => 1), throwsA(isA<ServerException>()));
      await expectLater(
        simulator(() => 1),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(await simulator(() => 1), 1, reason: 'queue drained');
    });

    test('random failure rate of 1 always fails', () async {
      final simulator = MockApiSimulator(
        latencyEnabled: false,
        randomFailureRate: 1,
      );
      await expectLater(simulator(() => 1), throwsA(isA<ApiException>()));
    });

    test('handler business exceptions propagate', () async {
      final simulator = MockApiSimulator(latencyEnabled: false);
      await expectLater(
        simulator<int>(() => throw const ValidationException('Invalid OTP')),
        throwsA(isA<ValidationException>()),
      );
    });

    test('applies latency when enabled', () async {
      final simulator = MockApiSimulator(
        latencyEnabled: true,
        minLatency: const Duration(milliseconds: 30),
        maxLatency: const Duration(milliseconds: 31),
      );
      final watch = Stopwatch()..start();
      await simulator(() => null);
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(25));
    });
  });

  group('MockDatabase', () {
    test('CRUD returns defensive copies', () {
      final db = MockDatabase()
        ..upsert('rides', 'r1', {
          'id': 'r1',
          'tags': ['a'],
        });

      final row = db.find('rides', 'r1')!;
      (row['tags'] as List).add('mutated');

      expect(db.find('rides', 'r1')!['tags'], ['a']);
      expect(db.all('rides'), hasLength(1));
      expect(db.delete('rides', 'r1'), isTrue);
      expect(db.find('rides', 'r1'), isNull);
      expect(db.delete('rides', 'r1'), isFalse);
    });

    test('seedIfEmpty seeds once', () {
      final db = MockDatabase()
        ..seedIfEmpty('faqs', {
          'f1': {'id': 'f1'},
        })
        ..seedIfEmpty('faqs', {
          'f2': {'id': 'f2'},
        });

      expect(db.all('faqs').map((r) => r['id']), ['f1']);
    });

    test('where filters rows', () {
      final db = MockDatabase()
        ..upsert('n', '1', {'read': true})
        ..upsert('n', '2', {'read': false});

      expect(db.where('n', (r) => r['read'] == false), hasLength(1));
    });

    test('persists tables across instances', () async {
      final prefs = InMemoryPreferencesService();
      MockDatabase(persistence: prefs)
          .upsert('wallet', 'me', {'balance': 250.0});
      await Future<void>.delayed(Duration.zero);

      final reloaded = MockDatabase(persistence: prefs);
      expect(reloaded.find('wallet', 'me'), {'balance': 250.0});
    });

    test('corrupt persisted data starts a fresh table', () {
      final prefs = InMemoryPreferencesService({'mock_db.wallet': '{not json'});
      expect(MockDatabase(persistence: prefs).all('wallet'), isEmpty);
    });

    test('nextId is unique', () {
      final db = MockDatabase();
      final ids = {for (var i = 0; i < 100; i++) db.nextId('ride')};
      expect(ids, hasLength(100));
    });
  });
}
