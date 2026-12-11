import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/error/failures.dart';
import 'package:ryvo_passenger/features/location/domain/usecases/location_usecases.dart';
import 'package:ryvo_passenger/shared/entities/geo_point.dart';
import 'package:ryvo_passenger/shared/enums/app_enums.dart';

import '../../helpers/auth_helpers.dart';
import '../../helpers/test_app.dart';

void main() {
  setUp(setUpTestDependencies);
  tearDown(sl.reset);

  group('SearchPlaces', () {
    test('short queries return nothing without a request', () async {
      final result = await sl<SearchPlaces>()(const SearchPlacesParams(' a '));
      expect(result.valueOrNull, isEmpty);
    });

    test('matches every term against name and address', () async {
      final result = await sl<SearchPlaces>()(
        const SearchPlacesParams('airport devanahalli'),
      );
      expect(result.valueOrNull!.single.name, contains('Airport'));
    });

    test('ranks results by distance when a position is known', () async {
      const nearWhitefield = GeoPoint(12.9866, 77.7366);
      final result = await sl<SearchPlaces>()(
        const SearchPlacesParams('bengaluru', near: nearWhitefield),
      );
      final places = result.valueOrNull!;
      expect(places, hasLength(8));
      final distances = places
          .map((p) => nearWhitefield.distanceKmTo(p.location))
          .toList();
      expect(distances, orderedEquals([...distances]..sort()));
    });

    test('unknown text returns an empty list', () async {
      final result = await sl<SearchPlaces>()(
        const SearchPlacesParams('zzqqxx'),
      );
      expect(result.valueOrNull, isEmpty);
    });
  });

  group('saved and recent places', () {
    test('require a signed-in user', () async {
      final result = await sl<GetSavedPlaces>()();
      expect(result.failureOrNull, isA<UnauthorizedFailure>());
    });

    test('the demo account has Home, Work and recent trips', () async {
      await signIn();
      final saved = (await sl<GetSavedPlaces>()()).valueOrNull!;
      expect(saved.map((p) => p.type), [
        SavedPlaceType.home,
        SavedPlaceType.work,
      ]);
      final recent = (await sl<GetRecentPlaces>()()).valueOrNull!;
      expect(recent.first.name, contains('Airport'));
    });

    test('a new account starts empty', () async {
      await signIn('9111111111');
      expect((await sl<GetSavedPlaces>()()).valueOrNull, isEmpty);
      expect((await sl<GetRecentPlaces>()()).valueOrNull, isEmpty);
    });

    test('saving Home replaces the previous Home', () async {
      await signIn();
      final place = (await sl<SearchPlaces>()(
        const SearchPlacesParams('cubbon park'),
      )).valueOrNull!.single;

      final saved = await sl<SavePlace>()(
        SavePlaceParams(type: SavedPlaceType.home, place: place),
      );
      expect(saved.valueOrNull!.label, 'Home');

      final all = (await sl<GetSavedPlaces>()()).valueOrNull!;
      final homes = all.where((p) => p.type == SavedPlaceType.home);
      expect(homes.single.place.name, 'Cubbon Park');
      expect(all, hasLength(2));
    });

    test('custom places need a name', () async {
      await signIn();
      final place = (await sl<ResolveAddress>()(
        const GeoPoint(12.9763, 77.5929),
      )).valueOrNull!;
      final result = await sl<SavePlace>()(
        SavePlaceParams(type: SavedPlaceType.other, place: place, label: ' '),
      );
      expect(result.failureOrNull, isA<ValidationFailure>());
    });

    test('deleting a saved place removes it', () async {
      await signIn();
      final work = (await sl<GetSavedPlaces>()()).valueOrNull!.last;
      expect((await sl<DeleteSavedPlace>()(work.id)).isOk, isTrue);
      expect((await sl<GetSavedPlaces>()()).valueOrNull, hasLength(1));
      expect(
        (await sl<DeleteSavedPlace>()(work.id)).failureOrNull,
        isA<NotFoundFailure>(),
      );
    });
  });

  group('ResolveAddress', () {
    test('names a point near a known place', () async {
      final place = (await sl<ResolveAddress>()(
        const GeoPoint(12.9354, 77.6247),
      )).valueOrNull!;
      expect(place.name, 'Near Koramangala 5th Block');
    });

    test('falls back to a pinned location far from known places', () async {
      final place = (await sl<ResolveAddress>()(const GeoPoint(12.5, 77.0)))
          .valueOrNull!;
      expect(place.name, 'Pinned location');
      expect(place.address, '12.50000, 77.00000');
    });
  });
}
