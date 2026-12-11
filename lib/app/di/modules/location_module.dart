import 'package:get_it/get_it.dart';

import '../../../core/mock/mock_api_simulator.dart';
import '../../../core/mock/mock_database.dart';
import '../../../core/mock/mock_session.dart';
import '../../../core/services/location_service.dart';
import '../../../features/location/data/datasources/location_data_source.dart';
import '../../../features/location/data/datasources/location_mock_data_source.dart';
import '../../../features/location/data/repositories/device_location_repository_impl.dart';
import '../../../features/location/data/repositories/location_repository_impl.dart';
import '../../../features/location/domain/repositories/device_location_repository.dart';
import '../../../features/location/domain/repositories/location_repository.dart';
import '../../../features/location/domain/usecases/location_usecases.dart';
import '../../../features/location/presentation/cubit/current_location_cubit.dart';
import '../../../features/location/presentation/cubit/places_cubit.dart';
import '../../../features/location/presentation/cubit/trip_planner_cubit.dart';

void registerLocationModule(GetIt sl) {
  sl
    ..registerLazySingleton<LocationDataSource>(
      () => LocationMockDataSource(
        simulator: sl<MockApiSimulator>(),
        database: sl<MockDatabase>(),
        session: sl<MockSession>(),
      ),
    )
    ..registerLazySingleton<LocationRepository>(
      () => LocationRepositoryImpl(sl<LocationDataSource>()),
    )
    ..registerLazySingleton<DeviceLocationRepository>(
      () => DeviceLocationRepositoryImpl(sl<LocationService>()),
    )
    ..registerLazySingleton(() => SearchPlaces(sl<LocationRepository>()))
    ..registerLazySingleton(() => GetRecentPlaces(sl<LocationRepository>()))
    ..registerLazySingleton(() => GetSavedPlaces(sl<LocationRepository>()))
    ..registerLazySingleton(() => SavePlace(sl<LocationRepository>()))
    ..registerLazySingleton(() => DeleteSavedPlace(sl<LocationRepository>()))
    ..registerLazySingleton(() => ResolveAddress(sl<LocationRepository>()))
    ..registerLazySingleton(
      () => LocateUser(
        device: sl<DeviceLocationRepository>(),
        places: sl<LocationRepository>(),
      ),
    )
    ..registerLazySingleton(
      () => OpenLocationSettings(sl<DeviceLocationRepository>()),
    )
    // Owned by the app widget (session-scoped), so factories.
    ..registerFactory(
      () => CurrentLocationCubit(
        locateUser: sl<LocateUser>(),
        resolveAddress: sl<ResolveAddress>(),
        openLocationSettings: sl<OpenLocationSettings>(),
      ),
    )
    ..registerFactory(TripPlannerCubit.new)
    ..registerFactory(
      () => PlacesCubit(
        getSavedPlaces: sl<GetSavedPlaces>(),
        getRecentPlaces: sl<GetRecentPlaces>(),
        savePlace: sl<SavePlace>(),
        deleteSavedPlace: sl<DeleteSavedPlace>(),
      ),
    );
}
