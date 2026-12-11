import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/config/app_config.dart';
import 'package:ryvo_passenger/core/mock/mock_api_simulator.dart';
import 'package:ryvo_passenger/core/mock/mock_ride_server.dart';
import 'package:ryvo_passenger/core/network/api_client.dart';
import 'package:ryvo_passenger/core/network/api_endpoints.dart';
import 'package:ryvo_passenger/core/services/location_service.dart';
import 'package:ryvo_passenger/features/authentication/domain/repositories/auth_repository.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/auth_session_cubit.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/login_cubit.dart';
import 'package:ryvo_passenger/features/authentication/presentation/cubit/register_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/current_location_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/places_cubit.dart';
import 'package:ryvo_passenger/features/location/presentation/cubit/trip_planner_cubit.dart';
import 'package:ryvo_passenger/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:ryvo_passenger/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:ryvo_passenger/features/payments/presentation/cubit/payment_methods_cubit.dart';
import 'package:ryvo_passenger/features/ride_booking/domain/entities/ride_page.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/bloc/ride_bloc.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_details_cubit.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_history_cubit.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/cubit/ride_selection_cubit.dart';
import 'package:ryvo_passenger/features/settings/presentation/cubit/theme_cubit.dart';
import 'package:ryvo_passenger/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:ryvo_passenger/features/wallet/presentation/cubit/wallet_cubit.dart';

import '../../helpers/test_app.dart';

void main() {
  tearDown(sl.reset);

  test('resolves the whole graph', () async {
    await setUpTestDependencies();

    expect(sl<AppConfig>(), testConfig);
    expect(sl<ApiClient>().dio.options.baseUrl, testConfig.apiBaseUrl);
    expect(sl<AuthRepository>(), isNotNull);
    expect(sl<LocationService>(), isA<FakeLocationService>());
    expect(sl<MockApiSimulator>().latencyEnabled, isFalse);
    expect(sl<ThemeCubit>(), same(sl<ThemeCubit>()));
  });

  test('session cubit is app-wide; screen cubits are fresh per use', () async {
    await setUpTestDependencies();
    expect(sl<AuthSessionCubit>(), same(sl<AuthSessionCubit>()));
    expect(sl<LoginCubit>(), isNot(same(sl<LoginCubit>())));
    expect(sl<RegisterCubit>(), isNot(same(sl<RegisterCubit>())));
    expect(sl<SplashCubit>(), isNotNull);
    expect(sl<OnboardingCubit>(), isNotNull);
    expect(sl<CurrentLocationCubit>(), isNotNull);
    expect(sl<TripPlannerCubit>(), isNotNull);
    expect(sl<PlacesCubit>(), isNotNull);
    expect(sl<NotificationsCubit>(), isNotNull);
    expect(sl<RideBloc>(), isNot(same(sl<RideBloc>())));
    expect(sl<PaymentMethodsCubit>(), isNotNull);
    expect(sl<WalletCubit>(), isNotNull);
    expect(sl<RideSelectionCubit>(), isNotNull);
    expect(
      sl<RideHistoryCubit>(param1: RideHistoryFilter.cancelled).filter,
      RideHistoryFilter.cancelled,
    );
    expect(sl<RideDetailsCubit>(param1: 'ride_1').rideId, 'ride_1');
    expect(sl<MockRideServer>(), same(sl<MockRideServer>()));
  });

  test('configureDependencies can run repeatedly (resets cleanly)', () async {
    await setUpTestDependencies();
    final first = sl<ThemeCubit>();
    await setUpTestDependencies();
    expect(first.isClosed, isTrue, reason: 'old singletons disposed');
    expect(sl<ThemeCubit>(), isNot(same(first)));
  });

  test('AppConfig.fromEnvironment points at the backend', () {
    final config = AppConfig.fromEnvironment();
    expect(config.apiBaseUrl, ApiEndpoints.baseUrl);
    expect(config.mapsEnabled, isFalse);
  });
}
