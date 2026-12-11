import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_dimensions.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_button.dart';
import '../cubit/onboarding_cubit.dart';

class _Slide {
  const _Slide(this.asset, this.title, this.body);

  final String asset;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    'assets/illustrations/onboarding_booking.svg',
    'Book a ride in seconds',
    'Set your destination, compare Bike, Auto, Mini, Sedan and Premium, and see the fare before you book.',
  ),
  _Slide(
    'assets/illustrations/onboarding_tracking.svg',
    'Follow every trip',
    'Watch your driver arrive, share your trip progress and know exactly when you will get there.',
  ),
  _Slide(
    'assets/illustrations/onboarding_payments.svg',
    'Pay your way, securely',
    'Cash, UPI, cards or Ryvo Wallet. Clear fare breakdowns and receipts for every ride.',
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncPage(BuildContext context, OnboardingState state) {
    if (state.completed) {
      context.goNamed(AppRoutes.login.name);
      return;
    }
    if (_controller.hasClients && _controller.page?.round() != state.page) {
      _controller.animateToPage(
        state.page,
        duration: AppDurations.slow,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();

    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listener: _syncPage,
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.maxContentWidth,
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: AnimatedOpacity(
                          opacity: state.isLastPage ? 0 : 1,
                          duration: AppDurations.fast,
                          child: TextButton(
                            onPressed: state.isLastPage ? null : cubit.finish,
                            child: const Text('Skip'),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _slides.length,
                        onPageChanged: cubit.pageChanged,
                        itemBuilder: (context, index) =>
                            _SlideView(slide: _slides[index]),
                      ),
                    ),
                    _PageDots(count: _slides.length, active: state.page),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: AppButton(
                        label: state.isLastPage ? 'Get started' : 'Continue',
                        onPressed: cubit.next,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = (constraints.maxHeight * 0.55).clamp(160.0, 320.0);
        return SingleChildScrollView(
          padding: AppSpacing.pagePadding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  slide.asset,
                  width: art,
                  height: art,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: AppSpacing.xxxl),
                Semantics(
                  header: true,
                  child: Text(
                    slide.title,
                    textAlign: TextAlign.center,
                    style: context.textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${active + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AppDurations.medium,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == active ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == active
                    ? context.colors.primary
                    : context.colors.outline,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
