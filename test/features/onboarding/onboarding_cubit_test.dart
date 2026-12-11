import 'package:flutter_test/flutter_test.dart';
import 'package:ryvo_passenger/app/di/injection.dart';
import 'package:ryvo_passenger/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:ryvo_passenger/features/onboarding/presentation/cubit/onboarding_cubit.dart';

import '../../helpers/test_app.dart';

void main() {
  setUp(setUpTestDependencies);
  tearDown(sl.reset);

  test('continue walks the pages, then completes and persists', () async {
    final cubit = sl<OnboardingCubit>();
    await cubit.next();
    await cubit.next();
    expect(cubit.state.isLastPage, isTrue);
    expect(sl<IsOnboardingCompleted>()(), isFalse);

    await cubit.next();
    expect(cubit.state.completed, isTrue);
    expect(sl<IsOnboardingCompleted>()(), isTrue);
  });

  test('skip completes from any page; invalid pages are ignored', () async {
    final cubit = sl<OnboardingCubit>()..pageChanged(7);
    expect(cubit.state.page, 0);
    await cubit.finish();
    expect(cubit.state.completed, isTrue);
  });
}
