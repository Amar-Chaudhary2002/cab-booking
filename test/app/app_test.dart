import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/app/app.dart';
import 'package:ryvo_passenger/app/dev/component_gallery_page.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/core/storage/preferences_service.dart';
import 'package:ryvo_passenger/core/storage/storage_keys.dart';

import '../helpers/test_app.dart';

void main() {
  tearDown(sl.reset);

  testWidgets('app boots with the DI graph and renders the start route', (
    tester,
  ) async {
    await setUpTestDependencies();
    await tester.pumpWidget(const RyvoApp(initialLocation: '/dev/components'));
    await tester.pumpAndSettle();

    expect(find.byType(ComponentGalleryPage), findsOneWidget);
    expect(find.text('Simulated fallback'), findsOneWidget);
  });

  testWidgets('switching to dark mode updates the theme and persists it', (
    tester,
  ) async {
    final prefs = InMemoryPreferencesService();
    await setUpTestDependencies(preferences: prefs);
    await tester.pumpWidget(const RyvoApp(initialLocation: '/dev/components'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(ComponentGalleryPage))).brightness,
      Brightness.dark,
    );
    expect(prefs.getString(StorageKeys.themePreference), 'dark');
  });

  testWidgets('a stored theme is applied on the first frame', (tester) async {
    await setUpTestDependencies(
      preferences: InMemoryPreferencesService({
        StorageKeys.themePreference: 'dark',
      }),
    );
    await tester.pumpWidget(const RyvoApp(initialLocation: '/dev/components'));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}
