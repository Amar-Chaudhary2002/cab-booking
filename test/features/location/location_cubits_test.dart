import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/services/location_service.dart';
import 'package:ryvo_passenger/core/state/state_status.dart';
import 'package:ryvo_passenger/features/location/domain/entities/location_defaults.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/current_location_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/location_search_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/places_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/trip_planner_cubit.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';
import 'package:ryvo_passenger/shared/entities/place.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';
import 'package:ryvo_passenger/shared/enums/ride_category.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/test_app.dart';

Place _place(String id, [double lat = 12.97, double lng = 77.59]) => Place(
  id: id,
  name: id,
  address: '$id address',
  location: GeoPoint(lat, lng),
);

void main() {
  tearDown(sl.reset);

  group('CurrentLocationCubit', () {
    late FakeLocationService device;

    Future<CurrentLocationCubit> build(FakeLocationService fake) async {
      device = fake;
      await setUpTestDependencies(locationService: fake);
      return sl<CurrentLocationCubit>();
    }

    test('locates the device and resolves the pickup address', () async {
      final cubit = await build(FakeLocationService());
      final locating = cubit.locate();
      expect(cubit.state.status, CurrentLocationStatus.locating);
      await locating;

      expect(cubit.state.status, CurrentLocationStatus.located);
      expect(cubit.state.isApproximate, isFalse);
      expect(cubit.state.position, const GeoPoint(12.9352, 77.6245));
      expect(cubit.state.address!.name, 'Near Koramangala 5th Block');
    });

    test('asks for permission once, and falls back when refused', () async {
      final cubit = await build(
        FakeLocationService(status: LocationAccessStatus.denied),
      );
      await cubit.locate();

      expect(device.requestCount, 1);
      expect(cubit.state.status, CurrentLocationStatus.permissionDenied);
      expect(cubit.state.needsAttention, isTrue);
      expect(cubit.state.position, LocationDefaults.fallbackCenter);
      expect(cubit.state.address, isNotNull, reason: 'approximate pickup');
    });

    test('granting permission at the prompt locates the user', () async {
      final cubit = await build(
        FakeLocationService(
          status: LocationAccessStatus.denied,
          statusAfterRequest: LocationAccessStatus.granted,
        ),
      );
      await cubit.locate();
      expect(cubit.state.status, CurrentLocationStatus.located);
    });

    test('permanent denial opens app settings', () async {
      final cubit = await build(
        FakeLocationService(status: LocationAccessStatus.permanentlyDenied),
      );
      await cubit.locate();
      expect(
        cubit.state.status,
        CurrentLocationStatus.permissionPermanentlyDenied,
      );
      await cubit.openSettings();
      expect(device.appSettingsOpened, 1);
      expect(device.requestCount, 0);
    });

    test('disabled location services open system settings', () async {
      final cubit = await build(
        FakeLocationService(status: LocationAccessStatus.serviceDisabled),
      );
      await cubit.locate();
      expect(cubit.state.status, CurrentLocationStatus.serviceDisabled);
      await cubit.openSettings();
      expect(device.locationSettingsOpened, 1);
    });

    test('no fix available is reported as unavailable', () async {
      final cubit = await build(
        FakeLocationService(
          positionError: const LocationUnavailableException(),
        ),
      );
      await cubit.locate();
      expect(cubit.state.status, CurrentLocationStatus.unavailable);
      expect(cubit.state.message, isNotNull);
    });
  });

  group('LocationSearchCubit', () {
    setUp(setUpTestDependencies);

    LocationSearchCubit build() => LocationSearchCubit(
      searchPlaces: sl(),
      near: () => null,
      debounce: const Duration(milliseconds: 50),
    );

    test('debounces typing into a single search', () async {
      final cubit = build();
      final states = <LocationSearchState>[];
      final sub = cubit.stream.listen(states.add);

      cubit
        ..queryChanged('ko')
        ..queryChanged('kor')
        ..queryChanged('koramangala');
      expect(cubit.state.status, StateStatus.loading);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.query, 'koramangala');
      expect(cubit.state.results.first.name, contains('Koramangala'));
      expect(
        states.where((s) => s.status == StateStatus.success),
        hasLength(1),
      );
      await sub.cancel();
      await cubit.close();
    });

    test('clearing the query cancels a pending search', () async {
      final cubit = build()
        ..queryChanged('airport')
        ..clear();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(cubit.state.status, StateStatus.initial);
      expect(cubit.state.results, isEmpty);
      await cubit.close();
    });

    test('reports empty results and failures, and retries', () async {
      final cubit = build()..queryChanged('zzqqxx');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(cubit.state.status, StateStatus.empty);

      sl<MockApiSimulator>().failNext(MockFault.timeout);
      cubit.queryChanged('airport');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(cubit.state.status, StateStatus.failure);
      expect(cubit.state.errorMessage, isNotNull);

      await cubit.retry();
      expect(cubit.state.status, StateStatus.success);
      await cubit.close();
    });
  });

  group('TripPlannerCubit', () {
    test('pickup follows the device until set manually', () {
      final cubit = TripPlannerCubit()..currentLocationResolved(_place('gps1'));
      expect(cubit.state.pickup!.id, 'gps1');
      cubit.currentLocationResolved(_place('gps2'));
      expect(cubit.state.pickup!.id, 'gps2');

      cubit
        ..setPickup(_place('manual'))
        ..currentLocationResolved(_place('gps3'));
      expect(cubit.state.pickup!.id, 'manual');
      expect(cubit.state.pickupIsCurrentLocation, isFalse);
    });

    test('is ready with distinct pickup and destination', () {
      final cubit = TripPlannerCubit()..setPickup(_place('a'));
      expect(cubit.state.isReady, isFalse);
      cubit.setDestination(_place('a'));
      expect(cubit.state.isReady, isFalse);
      cubit.setDestination(_place('b', 13.0, 77.6));
      expect(cubit.state.isReady, isTrue);
      expect(cubit.state.straightLineKm, greaterThan(3));
    });

    test('swap, clear and reset', () {
      final cubit = TripPlannerCubit()
        ..setPickup(_place('a'), isCurrentLocation: true)
        ..setDestination(_place('b'))
        ..preferCategory(RideCategory.auto)
        ..swap();
      expect(cubit.state.pickup!.id, 'b');
      expect(cubit.state.destination!.id, 'a');
      expect(cubit.state.pickupIsCurrentLocation, isFalse);
      expect(cubit.state.preferredCategory, RideCategory.auto);

      cubit.clearDestination();
      expect(cubit.state.destination, isNull);
      expect(cubit.state.preferredCategory, isNull);
      expect(cubit.state.pickup!.id, 'b');

      cubit.reset();
      expect(cubit.state, const TripPlannerState());
    });
  });

  group('PlacesCubit', () {
    setUp(setUpTestDependencies);

    test('loads saved and recent places once', () async {
      await signIn();
      final cubit = sl<PlacesCubit>();
      await cubit.loadIfNeeded();
      expect(cubit.state.status, StateStatus.success);
      expect(cubit.state.home, isNotNull);
      expect(cubit.state.work, isNotNull);
      expect(cubit.state.recent, isNotEmpty);
    });

    test('a failed load shows an error; retry recovers', () async {
      await signIn();
      final cubit = sl<PlacesCubit>();
      sl<MockApiSimulator>().failNext(MockFault.server, count: 2);
      await cubit.load();
      expect(cubit.state.status, StateStatus.failure);
      await cubit.load();
      expect(cubit.state.status, StateStatus.success);
    });

    test('saving Work replaces it in the list', () async {
      await signIn();
      final cubit = sl<PlacesCubit>();
      await cubit.load();
      final failure = await cubit.savePlace(
        type: SavedPlaceType.work,
        place: _place('plc_new_office'),
      );
      expect(failure, isNull);
      expect(cubit.state.saved, hasLength(2));
      expect(cubit.state.work!.place.id, 'plc_new_office');
    });

    test('a failed delete restores the place', () async {
      await signIn();
      final cubit = sl<PlacesCubit>();
      await cubit.load();
      final home = cubit.state.home!;

      sl<MockApiSimulator>().failNext(MockFault.network);
      final failure = await cubit.deletePlace(home.id);
      expect(failure, isNotNull);
      expect(cubit.state.home, home);

      expect(await cubit.deletePlace(home.id), isNull);
      expect(cubit.state.home, isNull);
    });
  });
}
