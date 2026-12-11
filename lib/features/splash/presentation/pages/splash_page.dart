import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../authentication/presentation/cubit/auth_session_cubit.dart';
import '../cubit/splash_cubit.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.6, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    context.read<SplashCubit>().start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _navigate(BuildContext context, SplashState state) {
    final session = state.session;
    if (session != null) {
      context.read<AuthSessionCubit>().sessionStarted(session);
    }
    final route = switch (state.destination!) {
      SplashDestination.onboarding => AppRoutes.onboarding,
      SplashDestination.login => AppRoutes.login,
      SplashDestination.home => AppRoutes.homeFor(
        session?.user?.userRole ?? UserRole.customer,
      ),
    };
    context.goNamed(route.name);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listenWhen: (previous, current) =>
          previous.destination == null && current.destination != null,
      listener: _navigate,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.violet, AppColors.violetDeep],
            ),
          ),
          child: Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(size: 96, onBrand: true),
                    const SizedBox(height: 20),
                    Text(
                      'ryvo',
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(color: Colors.white, letterSpacing: -1),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Rides, made simple',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
