import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_config.dart';
import '../features/authentication/presentation/cubit/auth_session_cubit.dart';
import '../features/driver/presentation/cubit/driver_dashboard_cubit.dart';
import '../features/location/presentation/cubit/current_location_cubit.dart';
import '../features/location/presentation/cubit/places_cubit.dart';
import '../features/location/presentation/cubit/trip_planner_cubit.dart';
import '../features/notifications/presentation/cubit/notifications_cubit.dart';
import '../features/payments/presentation/cubit/payment_methods_cubit.dart';
import '../features/ride_booking/presentation/bloc/ride_bloc.dart';
import '../features/settings/presentation/cubit/theme_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class RyvoApp extends StatefulWidget {
  const RyvoApp({super.key, this.initialLocation});

  /// Overrides the router's start location (used by tests).
  final String? initialLocation;

  @override
  State<RyvoApp> createState() => _RyvoAppState();
}

class _RyvoAppState extends State<RyvoApp> {
  final AuthSessionCubit _session = sl<AuthSessionCubit>();

  late final AppRouter _router = AppRouter(
    session: _session,
    initialLocation: widget.initialLocation,
  );

  // State shared by several screens of the signed-in area. Created here, above
  // the navigator, so every route sees the same instances.
  final CurrentLocationCubit _currentLocation = sl<CurrentLocationCubit>();
  final TripPlannerCubit _tripPlanner = sl<TripPlannerCubit>();
  final PlacesCubit _places = sl<PlacesCubit>();
  final NotificationsCubit _notifications = sl<NotificationsCubit>();
  final PaymentMethodsCubit _paymentMethods = sl<PaymentMethodsCubit>();
  final RideBloc _ride = sl<RideBloc>();
  final DriverDashboardCubit _driverDashboard = sl<DriverDashboardCubit>();

  @override
  void dispose() {
    _router.dispose();
    _currentLocation.close();
    _tripPlanner.close();
    _places.close();
    _notifications.close();
    _paymentMethods.close();
    _ride.close();
    _driverDashboard.close();
    super.dispose();
  }

  /// Another account must never see the previous user's data.
  void _onUserChanged(BuildContext context, AuthSessionState state) {
    _tripPlanner.reset();
    _places.reset();
    _notifications.reset();
    _paymentMethods.reset();
    _ride.add(const RideSessionReset());
    _driverDashboard.reset();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        RepositoryProvider<AppConfig>.value(value: sl<AppConfig>()),
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<AuthSessionCubit>.value(value: _session),
        BlocProvider<CurrentLocationCubit>.value(value: _currentLocation),
        BlocProvider<TripPlannerCubit>.value(value: _tripPlanner),
        BlocProvider<PlacesCubit>.value(value: _places),
        BlocProvider<NotificationsCubit>.value(value: _notifications),
        BlocProvider<PaymentMethodsCubit>.value(value: _paymentMethods),
        BlocProvider<RideBloc>.value(value: _ride),
        BlocProvider<DriverDashboardCubit>.value(value: _driverDashboard),
      ],
      child: BlocListener<AuthSessionCubit, AuthSessionState>(
        listenWhen: (previous, current) =>
            previous.user?.id != current.user?.id,
        listener: _onUserChanged,
        child: BlocBuilder<ThemeCubit, ThemeState>(
          buildWhen: (previous, current) =>
              previous.themeMode != current.themeMode,
          builder: (context, themeState) {
            return MaterialApp.router(
              title: 'Ryvo',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeState.themeMode,
              routerConfig: _router.config,
              builder: (context, child) {
                // Respect the user's text size, but cap extreme values that
                // would break fixed-height controls.
                final mediaQuery = MediaQuery.of(context);
                return MediaQuery(
                  data: mediaQuery.copyWith(
                    textScaler: mediaQuery.textScaler.clamp(
                      maxScaleFactor: 1.4,
                    ),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
