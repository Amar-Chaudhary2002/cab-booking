import 'package:get_it/get_it.dart';

import '../../../core/mock/mock_api_simulator.dart';
import '../../../core/mock/mock_ride_controls.dart';
import '../../../core/mock/mock_ride_server.dart';
import '../../../core/mock/mock_session.dart';
import '../../../features/driver_tracking/data/datasources/driver_tracking_data_source.dart';
import '../../../features/driver_tracking/data/datasources/driver_tracking_mock_data_source.dart';
import '../../../features/driver_tracking/data/repositories/driver_tracking_repository_impl.dart';
import '../../../features/driver_tracking/domain/repositories/driver_tracking_repository.dart';
import '../../../features/driver_tracking/domain/usecases/tracking_usecases.dart';
import '../../../features/payments/domain/usecases/payment_usecases.dart';
import '../../../features/ride_booking/data/datasources/ride_data_source.dart';
import '../../../features/ride_booking/data/datasources/ride_mock_data_source.dart';
import '../../../features/ride_booking/data/repositories/ride_repository_impl.dart';
import '../../../features/ride_booking/domain/entities/ride_page.dart';
import '../../../features/ride_booking/domain/repositories/ride_repository.dart';
import '../../../features/ride_booking/domain/services/fare_calculator.dart';
import '../../../features/ride_booking/domain/usecases/ride_usecases.dart';
import '../../../features/ride_booking/presentation/bloc/ride_bloc.dart';
import '../../../features/ride_booking/presentation/cubit/ride_details_cubit.dart';
import '../../../features/ride_booking/presentation/cubit/ride_history_cubit.dart';
import '../../../features/ride_booking/presentation/cubit/ride_selection_cubit.dart';
import '../../../features/wallet/domain/repositories/wallet_repository.dart';

/// Ride booking, lifecycle, history and driver tracking.
void registerRideModule(GetIt sl) {
  sl
    ..registerLazySingleton<RideDataSource>(
      () => RideMockDataSource(
        simulator: sl<MockApiSimulator>(),
        session: sl<MockSession>(),
        server: sl<MockRideServer>(),
      ),
    )
    ..registerLazySingleton<DriverTrackingDataSource>(
      () => DriverTrackingMockDataSource(
        simulator: sl<MockApiSimulator>(),
        session: sl<MockSession>(),
        rides: sl<MockRideServer>(),
        controls: sl<MockRideControls>(),
      ),
    )
    ..registerLazySingleton<RideRepository>(
      () => RideRepositoryImpl(sl<RideDataSource>()),
    )
    ..registerLazySingleton<DriverTrackingRepository>(
      () => DriverTrackingRepositoryImpl(sl<DriverTrackingDataSource>()),
    )
    ..registerLazySingleton(() => const FareCalculator())
    ..registerLazySingleton(
      () =>
          EstimateFare(sl<RideRepository>(), calculator: sl<FareCalculator>()),
    )
    ..registerLazySingleton(
      () => BookRide(sl<RideRepository>(), sl<WalletRepository>()),
    )
    ..registerLazySingleton(() => GetRide(sl<RideRepository>()))
    ..registerLazySingleton(() => GetActiveRide(sl<RideRepository>()))
    ..registerLazySingleton(() => GetRideHistory(sl<RideRepository>()))
    ..registerLazySingleton(() => CancelRide(sl<RideRepository>()))
    ..registerLazySingleton(() => RateRide(sl<RideRepository>()))
    ..registerLazySingleton(
      () => WatchRideTracking(sl<DriverTrackingRepository>()),
    )
    ..registerLazySingleton(
      () => GetNearbyDrivers(sl<DriverTrackingRepository>()),
    )
    // Session-scoped, owned by the app widget.
    ..registerFactory(
      () => RideBloc(
        bookRide: sl<BookRide>(),
        estimateFare: sl<EstimateFare>(),
        getRide: sl<GetRide>(),
        getActiveRide: sl<GetActiveRide>(),
        cancelRide: sl<CancelRide>(),
        rateRide: sl<RateRide>(),
        payForRide: sl<PayForRide>(),
        watchTracking: sl<WatchRideTracking>(),
      ),
    )
    // Screen-scoped.
    ..registerFactory(
      () => RideSelectionCubit(
        estimateFare: sl<EstimateFare>(),
        getNearbyDrivers: sl<GetNearbyDrivers>(),
      ),
    )
    ..registerFactoryParam<RideHistoryCubit, RideHistoryFilter, void>(
      (filter, _) =>
          RideHistoryCubit(getHistory: sl<GetRideHistory>(), filter: filter),
    )
    ..registerFactoryParam<RideDetailsCubit, String, void>(
      (rideId, _) => RideDetailsCubit(
        getRide: sl<GetRide>(),
        rateRide: sl<RateRide>(),
        rideId: rideId,
      ),
    );
}
