import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/pages/admin_home_page.dart';
import '../../features/authentication/presentation/cubit/auth_session_cubit.dart';
import '../../features/authentication/presentation/cubit/login_cubit.dart';
import '../../features/authentication/presentation/cubit/register_cubit.dart';
import '../../features/authentication/presentation/pages/login_page.dart';
import '../../features/authentication/presentation/pages/register_page.dart';
import '../../features/driver/domain/entities/driver_options.dart';
import '../../features/driver/presentation/cubit/document_upload_cubit.dart';
import '../../features/driver/presentation/cubit/driver_register_cubit.dart';
import '../../features/driver/presentation/cubit/vehicle_register_cubit.dart';
import '../../features/driver/presentation/pages/document_upload_page.dart';
import '../../features/driver/presentation/pages/driver_home_page.dart';
import '../../features/driver/presentation/pages/driver_register_page.dart';
import '../../features/driver/presentation/pages/vehicle_register_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/location/presentation/cubit/current_location_cubit.dart';
import '../../features/location/presentation/cubit/location_search_cubit.dart';
import '../../features/location/presentation/pages/location_search_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/onboarding/presentation/cubit/onboarding_cubit.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/payments/presentation/pages/payment_methods_page.dart';
import '../../features/profile/presentation/pages/account_page.dart';
import '../../features/ride_booking/domain/entities/fare_estimate.dart';
import '../../features/ride_booking/presentation/cubit/ride_details_cubit.dart';
import '../../features/ride_booking/presentation/cubit/ride_selection_cubit.dart';
import '../../features/ride_booking/presentation/pages/booking_confirmation_page.dart';
import '../../features/ride_booking/presentation/pages/ride_details_page.dart';
import '../../features/ride_booking/presentation/pages/ride_history_page.dart';
import '../../features/ride_booking/presentation/pages/ride_selection_page.dart';
import '../../features/ride_booking/presentation/pages/ride_tracking_page.dart';
import '../../features/splash/presentation/cubit/splash_cubit.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/wallet/presentation/cubit/wallet_cubit.dart';
import '../../features/wallet/presentation/pages/wallet_page.dart';
import '../dev/component_gallery_page.dart';
import '../di/injection.dart';
import '../shell/app_shell.dart';
import 'app_page_transitions.dart';
import 'route_guard.dart';
import 'route_names.dart';
import 'router_refresh.dart';

/// The app's [GoRouter] plus the session listener that drives its guard.
///
/// Navigation follows [AuthSessionCubit]: every session change re-runs
/// [resolveRedirect]. Developer routes exist only when `allowDevRoutes` is
/// true (debug builds).
class AppRouter {
  AppRouter({
    required AuthSessionCubit session,
    String? initialLocation,
    bool allowDevRoutes = kDebugMode,
  }) : _refresh = StreamRefreshListenable(session.stream) {
    config = _build(session, initialLocation, allowDevRoutes);
  }

  final StreamRefreshListenable _refresh;
  late final GoRouter config;

  void dispose() {
    config.dispose();
    _refresh.dispose();
  }

  GoRouter _build(
    AuthSessionCubit session,
    String? initialLocation,
    bool allowDevRoutes,
  ) {
    final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

    return GoRouter(
      navigatorKey: rootKey,
      initialLocation: initialLocation ?? AppRoutes.splash.path,
      debugLogDiagnostics: kDebugMode,
      refreshListenable: _refresh,
      redirect: (context, state) => resolveRedirect(
        location: state.uri.toString(),
        status: session.state.status,
        role: session.state.user?.userRole ?? UserRole.customer,
        allowDevRoutes: allowDevRoutes,
      ),
      routes: [
        GoRoute(
          name: AppRoutes.splash.name,
          path: AppRoutes.splash.path,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            BlocProvider(
              create: (_) => sl<SplashCubit>(),
              child: const SplashPage(),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.onboarding.name,
          path: AppRoutes.onboarding.path,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            BlocProvider(
              create: (_) => sl<OnboardingCubit>(),
              child: const OnboardingPage(),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.login.name,
          path: AppRoutes.login.path,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            BlocProvider(
              create: (_) => sl<LoginCubit>(),
              child: LoginPage(
                initialEmailOrPhone: state.uri.queryParameters['email'],
              ),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.register.name,
          path: AppRoutes.register.path,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            BlocProvider(
              create: (_) => sl<RegisterCubit>(),
              child: const RegisterPage(),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.driverRegister.name,
          path: AppRoutes.driverRegister.path,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            BlocProvider(
              create: (_) => sl<DriverRegisterCubit>(),
              child: const DriverRegisterPage(),
            ),
          ),
        ),
        // Driver section.
        GoRoute(
          name: AppRoutes.driverHome.name,
          path: AppRoutes.driverHome.path,
          pageBuilder: (context, state) =>
              AppPageTransitions.fade(state, const DriverHomePage()),
          routes: [
            GoRoute(
              name: AppRoutes.driverDocumentUpload.name,
              path: 'documents/upload',
              pageBuilder: (context, state) {
                final type = state.uri.queryParameters['type'];
                return MaterialPage(
                  key: state.pageKey,
                  child: BlocProvider(
                    create: (_) => sl<DocumentUploadCubit>(
                      param1: DriverOptions.documentTypes
                          .where((t) => t.value == type)
                          .firstOrNull,
                    ),
                    child: const DocumentUploadPage(),
                  ),
                );
              },
            ),
            GoRoute(
              name: AppRoutes.driverVehicleRegister.name,
              path: 'vehicles/new',
              pageBuilder: (context, state) => MaterialPage(
                key: state.pageKey,
                child: BlocProvider(
                  create: (_) => sl<VehicleRegisterCubit>(),
                  child: const VehicleRegisterPage(),
                ),
              ),
            ),
          ],
        ),
        // Admin section.
        GoRoute(
          name: AppRoutes.adminHome.name,
          path: AppRoutes.adminHome.path,
          pageBuilder: (context, state) =>
              AppPageTransitions.fade(state, const AdminHomePage()),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  name: AppRoutes.home.name,
                  path: AppRoutes.home.path,
                  builder: (context, state) => const HomePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  name: AppRoutes.rides.name,
                  path: AppRoutes.rides.path,
                  builder: (context, state) => const RideHistoryPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  name: AppRoutes.wallet.name,
                  path: AppRoutes.wallet.path,
                  builder: (context, state) => BlocProvider(
                    create: (_) => sl<WalletCubit>(),
                    child: const WalletPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  name: AppRoutes.account.name,
                  path: AppRoutes.account.path,
                  builder: (context, state) => const AccountPage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          name: AppRoutes.locationSearch.name,
          path: AppRoutes.locationSearch.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => AppPageTransitions.slideUp(
            state,
            BlocProvider(
              create: (context) => LocationSearchCubit(
                searchPlaces: sl(),
                near: () => context.read<CurrentLocationCubit>().state.position,
              ),
              child: LocationSearchPage(
                target: LocationSearchTarget.parse(
                  state.uri.queryParameters['target'],
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.rideSelection.name,
          path: AppRoutes.rideSelection.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) => sl<RideSelectionCubit>(),
              child: const RideSelectionPage(),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.bookingConfirmation.name,
          path: AppRoutes.bookingConfirmation.path,
          parentNavigatorKey: rootKey,
          // The draft only travels in memory: without it, choose a ride again.
          redirect: (context, state) =>
              state.extra is BookingDraft ? null : AppRoutes.rideSelection.path,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: BookingConfirmationPage(draft: state.extra! as BookingDraft),
          ),
        ),
        GoRoute(
          name: AppRoutes.rideTracking.name,
          path: AppRoutes.rideTracking.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => AppPageTransitions.fade(
            state,
            RideTrackingPage(rideId: state.pathParameters['rideId']!),
          ),
        ),
        GoRoute(
          name: AppRoutes.rideDetails.name,
          path: AppRoutes.rideDetails.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) =>
                  sl<RideDetailsCubit>(param1: state.pathParameters['rideId']),
              child: const RideDetailsPage(),
            ),
          ),
        ),
        GoRoute(
          name: AppRoutes.paymentMethods.name,
          path: AppRoutes.paymentMethods.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: const PaymentMethodsPage(),
          ),
        ),
        GoRoute(
          name: AppRoutes.notifications.name,
          path: AppRoutes.notifications.path,
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: const NotificationsPage(),
          ),
        ),
        if (allowDevRoutes)
          GoRoute(
            name: AppRoutes.componentGallery.name,
            path: AppRoutes.componentGallery.path,
            pageBuilder: (context, state) =>
                AppPageTransitions.fade(state, const ComponentGalleryPage()),
          ),
      ],
    );
  }
}
