import '../../shared/enums/user_role.dart';

/// Every route path and name in one place.
///
/// Navigate with names (`context.goNamed(AppRoutes.home.name)`) so paths can
/// change without touching call sites.
final class AppRoute {
  const AppRoute(this.name, this.path);

  final String name;
  final String path;
}

abstract final class AppRoutes {
  // Entry
  static const splash = AppRoute('splash', '/splash');
  static const onboarding = AppRoute('onboarding', '/onboarding');

  // Authentication
  static const login = AppRoute('login', '/login');
  static const register = AppRoute('register', '/register');
  static const driverRegister = AppRoute('driverRegister', '/register/driver');

  // Main shell tabs
  static const home = AppRoute('home', '/home');
  static const rides = AppRoute('rides', '/rides');
  static const wallet = AppRoute('wallet', '/wallet');
  static const account = AppRoute('account', '/account');

  // Booking flow
  static const locationSearch = AppRoute('locationSearch', '/search');
  static const rideSelection = AppRoute('rideSelection', '/book/select');
  static const bookingConfirmation = AppRoute(
    'bookingConfirmation',
    '/book/confirm',
  );
  static const rideTracking = AppRoute('rideTracking', '/ride/:rideId');
  static const rideDetails = AppRoute('rideDetails', '/rides/:rideId');

  // Account
  static const profile = AppRoute('profile', '/account/profile');
  static const editProfile = AppRoute('editProfile', '/account/profile/edit');
  static const savedPlaces = AppRoute('savedPlaces', '/account/places');
  static const paymentMethods = AppRoute('paymentMethods', '/account/payments');
  static const notifications = AppRoute('notifications', '/notifications');
  static const support = AppRoute('support', '/support');
  static const supportTicket = AppRoute(
    'supportTicket',
    '/support/tickets/:ticketId',
  );
  static const settings = AppRoute('settings', '/account/settings');

  // Driver section
  static const driverHome = AppRoute('driverHome', '/driver');
  static const driverDocumentUpload = AppRoute(
    'driverDocumentUpload',
    '/driver/documents/upload',
  );
  static const driverVehicleRegister = AppRoute(
    'driverVehicleRegister',
    '/driver/vehicles/new',
  );

  // Admin section
  static const adminHome = AppRoute('adminHome', '/admin');

  // Developer tools (debug builds only)
  static const componentGallery = AppRoute(
    'componentGallery',
    '/dev/components',
  );

  /// Reachable without a session.
  static const Set<String> publicPaths = {
    '/splash',
    '/onboarding',
    '/login',
    '/register',
    '/register/driver',
  };

  /// Pages a signed-in user should never see.
  static const Set<String> signedOutOnlyPaths = {
    '/onboarding',
    '/login',
    '/register',
    '/register/driver',
  };

  /// Where each role lands after signing in.
  static AppRoute homeFor(UserRole role) => switch (role) {
    UserRole.customer => home,
    UserRole.driver => driverHome,
    UserRole.admin => adminHome,
  };

  /// The role whose section [path] belongs to.
  static UserRole sectionOf(String path) {
    if (path == '/driver' || path.startsWith('/driver/')) {
      return UserRole.driver;
    }
    if (path == '/admin' || path.startsWith('/admin/')) return UserRole.admin;
    return UserRole.customer;
  }
}
