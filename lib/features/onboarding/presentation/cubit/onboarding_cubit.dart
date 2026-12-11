import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/onboarding_usecases.dart';

part 'onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({required this._completeOnboarding})
    : super(const OnboardingState());

  static const int pageCount = 3;

  final CompleteOnboarding _completeOnboarding;

  void pageChanged(int page) {
    if (page == state.page || page < 0 || page >= state.pageCount) return;
    emit(OnboardingState(page: page));
  }

  /// "Continue": next page, or finish on the last one.
  Future<void> next() async {
    if (state.isLastPage) return finish();
    emit(OnboardingState(page: state.page + 1));
  }

  /// "Skip" and "Get started". A storage failure is not fatal: the user just
  /// sees onboarding again next launch.
  Future<void> finish() async {
    if (state.completed) return;
    await _completeOnboarding();
    emit(OnboardingState(page: state.page, completed: true));
  }
}
