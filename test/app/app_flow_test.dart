import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/app/app.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/features/admin/presentation/pages/admin_home_page.dart';
import 'package:ryvo_passenger/features/authentication/presentation/pages/login_page.dart';
import 'package:ryvo_passenger/features/authentication/presentation/pages/register_page.dart';
import 'package:ryvo_passenger/features/driver/presentation/pages/driver_home_page.dart';
import 'package:ryvo_passenger/features/home/presentation/pages/home_page.dart';
import 'package:ryvo_passenger/features/location/presentation/pages/location_search_page.dart';
import 'package:ryvo_passenger/features/notifications/presentation/pages/notifications_page.dart';
import 'package:ryvo_passenger/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:ryvo_passenger/features/profile/presentation/pages/account_page.dart';

import '../helpers/auth_helpers.dart';
import '../helpers/test_app.dart';

/// Advances frame by frame. The home map animates continuously, so
/// `pumpAndSettle` would never return there.
Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

/// Scrolls the home sheet until [finder] is built and visible.
Future<void> _scrollSheetTo(WidgetTester tester, Finder finder) =>
    tester.dragUntilVisible(
      finder,
      find
          .descendant(
            of: find.byType(DraggableScrollableSheet),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -200),
    );

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await _pumpFor(tester, const Duration(milliseconds: 600));
}

Future<void> _signIn(
  WidgetTester tester, {
  String password = 'secret123',
}) async {
  await tester.enterText(find.byType(TextField).at(0), 'aarav@example.com');
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.pump();
  await _tapText(tester, 'Sign in');
  await _pumpFor(tester, const Duration(seconds: 1));
}

void main() {
  tearDown(sl.reset);

  testWidgets('first launch: onboarding → login → register → home, '
      'then log out', (tester) async {
    await setUpTestDependencies(
      httpAdapter: fakeAuthApi(
        sub: 'usr_new',
        user: userJson(fullName: 'Priya Nair', email: 'priya@example.com'),
      ),
    );
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    expect(find.byType(OnboardingPage), findsOneWidget);

    await _tapText(tester, 'Skip');
    expect(find.byType(LoginPage), findsOneWidget);

    await _tapText(tester, 'Create an account');
    expect(find.byType(RegisterPage), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Priya Nair');
    await tester.enterText(find.byType(TextField).at(1), 'priya@example.com');
    await tester.enterText(find.byType(TextField).at(2), '9123456780');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await tester.pump();
    await _tapText(tester, 'Create account');
    await _pumpFor(tester, const Duration(seconds: 1));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.textContaining('Priya'), findsOneWidget);
    expect(find.text('Where are you going?'), findsOneWidget);
    await _scrollSheetTo(tester, find.text('No recent trips'));
    expect(find.text('No recent trips'), findsOneWidget);

    await tester.tap(find.text('Account').last);
    await _pumpFor(tester, const Duration(milliseconds: 600));
    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.text('Priya Nair'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Log out'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(AccountPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _tapText(tester, 'Log out');
    await _tapText(tester, 'Log out'); // confirm in the dialog
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('returning user: home, notifications and planning a trip', (
    tester,
  ) async {
    await setUpTestDependencies(httpAdapter: fakeAuthApi());
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    await _tapText(tester, 'Skip');
    await _signIn(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.textContaining('Aarav'), findsOneWidget);

    // Unread badge → notifications.
    await tester.tap(find.byTooltip('Notifications, 2 unread'));
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(NotificationsPage), findsOneWidget);
    await _tapText(tester, 'Mark all read');
    expect(find.text('Mark all read'), findsNothing);
    await tester.pageBack();
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byTooltip('Notifications'), findsOneWidget);

    // Search for a destination.
    await _tapText(tester, 'Where are you going?');
    expect(find.byType(LocationSearchPage), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'cubbon');
    await _pumpFor(tester, const Duration(seconds: 1));
    await _tapText(tester, 'Cubbon Park');
    await _pumpFor(tester, const Duration(seconds: 1));

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('DROP-OFF'), findsOneWidget);
    expect(find.text('Cubbon Park'), findsWidgets);

    await tester.tap(find.byTooltip('Clear destination'));
    await _pumpFor(tester, const Duration(milliseconds: 300));
    expect(find.text('Where are you going?'), findsOneWidget);

    // Recent destinations from the seeded trip history.
    await _scrollSheetTo(tester, find.text('Kempegowda International Airport'));
    expect(find.text('Kempegowda International Airport'), findsOneWidget);
  });

  testWidgets('a wrong password shows the server message', (tester) async {
    await setUpTestDependencies(httpAdapter: fakeAuthApi());
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    await _tapText(tester, 'Skip');
    await _signIn(tester, password: 'wrong-pass');

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Invalid email/phone or password.'), findsOneWidget);
  });

  testWidgets('a driver signs in to the driver section, then logs out', (
    tester,
  ) async {
    await setUpTestDependencies(
      httpAdapter: fakeAuthApi(
        sub: '21',
        user: userJson(id: 21, fullName: 'Imran Khan', role: 'driver'),
      ),
    );
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    await _tapText(tester, 'Skip');
    await _signIn(tester);

    expect(find.byType(DriverHomePage), findsOneWidget);
    expect(find.text('Imran Khan'), findsOneWidget);
    expect(find.text('Driving licence'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Register your vehicle'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Register your vehicle'), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await _pumpFor(tester, const Duration(milliseconds: 600));
    await _tapText(tester, 'Log out'); // confirm
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('an admin signs in to the admin section', (tester) async {
    await setUpTestDependencies(
      httpAdapter: fakeAuthApi(
        sub: '1',
        user: userJson(id: 1, fullName: 'Admin', role: 'admin'),
      ),
    );
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    await _tapText(tester, 'Skip');
    await _signIn(tester);

    expect(find.byType(AdminHomePage), findsOneWidget);
    expect(find.text('Admin · Drivers'), findsOneWidget);
    await tester.tap(find.text('Vehicles').last);
    await _pumpFor(tester, const Duration(milliseconds: 600));
    expect(find.text('Admin · Vehicles'), findsOneWidget);
  });
}
