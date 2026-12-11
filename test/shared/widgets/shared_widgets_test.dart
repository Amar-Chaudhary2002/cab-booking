import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ryvo_passenger/core/extensions/context_extensions.dart';
import 'package:ryvo_passenger/shared/widgets/app_avatar.dart';
import 'package:ryvo_passenger/shared/widgets/app_bottom_sheet.dart';
import 'package:ryvo_passenger/shared/widgets/app_button.dart';
import 'package:ryvo_passenger/shared/widgets/app_card.dart';
import 'package:ryvo_passenger/shared/widgets/app_state_views.dart';
import 'package:ryvo_passenger/shared/widgets/app_text_field.dart';

import '../../helpers/test_app.dart';

void main() {
  group('AppButton', () {
    testWidgets('fires onPressed', (tester) async {
      var taps = 0;
      await tester.pumpThemed(
        AppButton(label: 'Book', onPressed: () => taps++),
      );

      await tester.tap(find.text('Book'));
      expect(taps, 1);
    });

    testWidgets('shows spinner and ignores taps while loading', (tester) async {
      var taps = 0;
      await tester.pumpThemed(
        AppButton(label: 'Book', isLoading: true, onPressed: () => taps++),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Book'), findsNothing);
      await tester.tap(find.byType(AppButton));
      expect(taps, 0);
    });

    testWidgets('every variant renders in light and dark themes', (
      tester,
    ) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpThemed(
          Column(
            children: [
              for (final variant in AppButtonVariant.values)
                AppButton(
                  label: variant.name,
                  variant: variant,
                  onPressed: () {},
                ),
            ],
          ),
          themeMode: mode,
        );
        for (final variant in AppButtonVariant.values) {
          expect(find.text(variant.name), findsOneWidget);
        }
      }
    });
  });

  testWidgets('AppTextField validates on interaction', (tester) async {
    await tester.pumpThemed(
      Form(
        child: AppTextField(
          label: 'Email',
          validator: (v) => (v ?? '').contains('@') ? null : 'Invalid email',
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'nope');
    await tester.pump();
    expect(find.text('Invalid email'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'a@b.co');
    await tester.pump();
    expect(find.text('Invalid email'), findsNothing);
  });

  testWidgets('AppCard handles taps', (tester) async {
    var tapped = false;
    await tester.pumpThemed(
      AppCard(
        onTap: () => tapped = true,
        selected: true,
        child: const Text('Mini'),
      ),
    );
    await tester.tap(find.text('Mini'));
    expect(tapped, isTrue);
  });

  testWidgets('AppErrorWidget shows message and retries', (tester) async {
    var retried = false;
    await tester.pumpThemed(
      AppErrorWidget(message: 'No internet', onRetry: () => retried = true),
    );

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('No internet'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  testWidgets('AppErrorWidget hides retry when not retryable', (tester) async {
    await tester.pumpThemed(const AppErrorWidget(message: 'Nope'));
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('AppEmptyWidget shows optional action', (tester) async {
    var acted = false;
    await tester.pumpThemed(
      AppEmptyWidget(
        title: 'No rides yet',
        message: 'Book your first ride',
        actionLabel: 'Book now',
        onAction: () => acted = true,
      ),
    );
    await tester.tap(find.text('Book now'));
    expect(acted, isTrue);
  });

  testWidgets('AppAvatar falls back to initials', (tester) async {
    await tester.pumpThemed(const AppAvatar(name: 'asha rao'));
    expect(find.text('AR'), findsOneWidget);
  });

  testWidgets('AppBottomSheet opens with title and closes', (tester) async {
    await tester.pumpThemed(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => AppBottomSheet.show<void>(
            context: context,
            title: 'Payment',
            builder: (sheet) => TextButton(
              onPressed: () => Navigator.of(sheet).pop(),
              child: const Text('Close sheet'),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);

    await tester.tap(find.text('Close sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsNothing);
  });

  testWidgets('showAppSnackBar replaces the current message', (tester) async {
    await tester.pumpThemed(
      Builder(
        builder: (context) => TextButton(
          onPressed: () {
            context
              ..showAppSnackBar('First')
              ..showAppSnackBar('Saved', tone: SnackBarTone.success);
          },
          child: const Text('Go'),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('First'), findsNothing);
  });
}
