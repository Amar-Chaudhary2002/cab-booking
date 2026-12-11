import '../../features/authentication/domain/entities/session.dart';
import '../../shared/enums/user_role.dart';
import 'route_names.dart';

export '../../features/authentication/domain/entities/session.dart'
    show SessionStatus;
export '../../shared/enums/user_role.dart' show UserRole;

/// Pure redirect rules used by GoRouter's `redirect`. Kept free of Flutter
/// so every rule is unit-tested.
///
/// The app has one section per role: `/driver/...` for drivers,
/// `/admin/...` for admins and everything else for customers. A signed-in
/// user can only open their own section.
///
/// Returns the path to redirect to, or null to allow [location].
String? resolveRedirect({
  required String location,
  required SessionStatus status,
  UserRole role = UserRole.customer,
  bool allowDevRoutes = false,
}) {
  final path = Uri.parse(location).path;

  if (path.startsWith('/dev/')) {
    return allowDevRoutes ? null : AppRoutes.splash.path;
  }

  switch (status) {
    case SessionStatus.unknown:
      return path == AppRoutes.splash.path ? null : AppRoutes.splash.path;

    case SessionStatus.unauthenticated:
      return AppRoutes.publicPaths.contains(path) ? null : AppRoutes.login.path;

    case SessionStatus.authenticated:
      final home = AppRoutes.homeFor(role).path;
      if (AppRoutes.signedOutOnlyPaths.contains(path) ||
          path == AppRoutes.splash.path) {
        return home;
      }
      return AppRoutes.sectionOf(path) == role ? null : home;
  }
}
