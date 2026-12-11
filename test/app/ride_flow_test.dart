import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/app/app.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/features/home/presentation/pages/home_page.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/pages/booking_confirmation_page.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/pages/ride_history_page.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/pages/ride_selection_page.dart';
import 'package:ryvo_passenger/features/ride_booking/presentation/pages/ride_tracking_page.dart';

import '../helpers/auth_helpers.dart';
import '../helpers/ride_helpers.dart';
import '../helpers/test_app.dart';

/// Advances frame by frame: maps and the search pulse animate forever, so
/// `pumpAndSettle` would never return.
Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _pumpFor(tester, const Duration(milliseconds: 600));
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text).last);

void main() {
  tearDown(sl.reset);

  testWidgets('book a ride from destination to completion, then see it in '
      'history', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await setUpTestDependencies(httpAdapter: fakeAuthApi());
    final clock = RideClock();

    // Sign in with the demo account.
    await tester.pumpWidget(const RyvoApp());
    await _pumpFor(tester, const Duration(seconds: 2));
    await _tapText(tester, 'Skip');
    await tester.enterText(find.byType(TextField).at(0), 'aarav@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.pump();
    await _tapText(tester, 'Sign in');
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(HomePage), findsOneWidget);

    // Destination (pickup is the fake device location in Koramangala).
    await _tapText(tester, 'Where are you going?');
    await tester.enterText(find.byType(TextField).last, 'cubbon');
    await _pumpFor(tester, const Duration(seconds: 1));
    await _tapText(tester, 'Cubbon Park');
    await _pumpFor(tester, const Duration(seconds: 1));

    // Ride options.
    await _tapText(tester, 'Choose a ride');
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(RideSelectionPage), findsOneWidget);
    final options = find
        .descendant(
          of: find.byType(RideSelectionPage),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final name in ['Bike', 'Auto', 'Mini', 'Sedan', 'Premium']) {
      await tester.scrollUntilVisible(find.text(name), 80, scrollable: options);
      expect(find.text(name), findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.text('Auto'),
      -80,
      scrollable: options,
    );
    await _tapText(tester, 'Auto');
    expect(find.textContaining('Choose Auto ·'), findsOneWidget);
    await _tap(tester, find.textContaining('Choose Auto ·'));

    // Confirmation: fare breakdown and payment method.
    expect(find.byType(BookingConfirmationPage), findsOneWidget);
    expect(find.text('Fare breakdown'), findsOneWidget);
    expect(find.text('Booking fee'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('UPI'),
      120,
      scrollable: find
          .descendant(
            of: find.byType(BookingConfirmationPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('UPI'), findsOneWidget);
    await _tapText(tester, 'Confirm booking');
    await _pumpFor(tester, const Duration(seconds: 1));

    // Searching.
    expect(find.byType(RideTrackingPage), findsOneWidget);
    expect(find.text('Finding your Auto'), findsOneWidget);
    expect(find.text('Simulated driver movement'), findsOneWidget);

    // Driver assigned and on the way.
    clock.advance(const Duration(seconds: 10));
    await _pumpFor(tester, const Duration(seconds: 3));
    expect(find.textContaining('Driver arriving'), findsOneWidget);
    expect(find.text('PIN'), findsOneWidget);
    await _tapText(tester, 'Call');
    expect(find.textContaining('no call will be placed'), findsOneWidget);
    await _tapText(tester, 'Close');

    // On trip.
    clock.advance(const Duration(seconds: 30));
    await _pumpFor(tester, const Duration(seconds: 3));
    expect(find.textContaining('to destination'), findsOneWidget);
    expect(find.text('Cancel ride'), findsNothing);

    // Completed and paid.
    clock.advance(const Duration(minutes: 2));
    await _pumpFor(tester, const Duration(seconds: 3));
    // The mock payment needs a slice of real async time to finish; the fake
    // test clock alone does not flush it.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.text("You've arrived"), findsOneWidget);
    expect(find.textContaining('Paid ₹'), findsOneWidget);

    // Rate the driver.
    await _tap(tester, find.byTooltip('5 stars'));
    await _tapText(tester, 'Submit rating');
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.textContaining('Thanks for rating'), findsOneWidget);

    // Done: back home with a fresh planner.
    await _tapText(tester, 'Done');
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Where are you going?'), findsOneWidget);

    // The trip is first in history.
    await _tapText(tester, 'Rides');
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(find.byType(RideHistoryPage), findsOneWidget);
    final firstTile = find.byType(RideHistoryTile).first;
    expect(
      find.descendant(of: firstTile, matching: find.text('Cubbon Park')),
      findsOneWidget,
    );
  });
}
