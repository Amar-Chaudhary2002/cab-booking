import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/router/route_guard.dart';

void main() {
  String? redirect(
    String location,
    SessionStatus status, {
    bool dev = false,
    UserRole role = UserRole.customer,
  }) => resolveRedirect(
    location: location,
    status: status,
    role: role,
    allowDevRoutes: dev,
  );

  group('unknown session', () {
    test('only splash is reachable', () {
      expect(redirect('/splash', SessionStatus.unknown), isNull);
      expect(redirect('/home', SessionStatus.unknown), '/splash');
      expect(redirect('/login', SessionStatus.unknown), '/splash');
    });
  });

  group('signed out', () {
    test('public routes are allowed', () {
      for (final path in ['/splash', '/onboarding', '/login', '/register']) {
        expect(
          redirect(path, SessionStatus.unauthenticated),
          isNull,
          reason: path,
        );
      }
    });

    test('protected routes go to login, query strings ignored', () {
      expect(redirect('/home', SessionStatus.unauthenticated), '/login');
      expect(
        redirect('/ride/abc?x=1', SessionStatus.unauthenticated),
        '/login',
      );
    });
  });

  group('signed in', () {
    test('app routes are allowed', () {
      expect(redirect('/home', SessionStatus.authenticated), isNull);
      expect(redirect('/rides/r1', SessionStatus.authenticated), isNull);
    });

    test('signed-out pages and splash bounce to home', () {
      for (final path in ['/splash', '/login', '/onboarding', '/register']) {
        expect(
          redirect(path, SessionStatus.authenticated),
          '/home',
          reason: path,
        );
      }
    });
  });

  test('dev routes only when allowed', () {
    expect(
      redirect('/dev/components', SessionStatus.authenticated, dev: true),
      isNull,
    );
    expect(redirect('/dev/components', SessionStatus.authenticated), '/splash');
  });

  group('role sections', () {
    test('drivers land in and stay inside the driver section', () {
      const role = UserRole.driver;
      expect(
        redirect('/login', SessionStatus.authenticated, role: role),
        '/driver',
      );
      expect(
        redirect('/splash', SessionStatus.authenticated, role: role),
        '/driver',
      );
      expect(
        redirect('/home', SessionStatus.authenticated, role: role),
        '/driver',
      );
      expect(
        redirect('/admin', SessionStatus.authenticated, role: role),
        '/driver',
      );
      expect(
        redirect('/driver', SessionStatus.authenticated, role: role),
        isNull,
      );
      expect(
        redirect(
          '/driver/documents/upload?type=x',
          SessionStatus.authenticated,
          role: role,
        ),
        isNull,
      );
    });

    test('admins land in and stay inside the admin section', () {
      const role = UserRole.admin;
      expect(
        redirect('/login', SessionStatus.authenticated, role: role),
        '/admin',
      );
      expect(
        redirect('/home', SessionStatus.authenticated, role: role),
        '/admin',
      );
      expect(
        redirect('/driver', SessionStatus.authenticated, role: role),
        '/admin',
      );
      expect(
        redirect('/admin', SessionStatus.authenticated, role: role),
        isNull,
      );
    });

    test('customers cannot open driver or admin pages', () {
      expect(redirect('/driver', SessionStatus.authenticated), '/home');
      expect(redirect('/admin', SessionStatus.authenticated), '/home');
      expect(redirect('/rides/r1', SessionStatus.authenticated), isNull);
    });
  });
}
