part of 'onboarding_cubit.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    this.page = 0,
    this.pageCount = OnboardingCubit.pageCount,
    this.completed = false,
  });

  final int page;
  final int pageCount;
  final bool completed;

  bool get isLastPage => page == pageCount - 1;

  @override
  List<Object?> get props => [page, pageCount, completed];
}
