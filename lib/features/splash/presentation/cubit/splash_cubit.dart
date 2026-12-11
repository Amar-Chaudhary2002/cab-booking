import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../authentication/domain/entities/session.dart';
import '../../../authentication/domain/repositories/auth_repository.dart';
import '../../../onboarding/domain/usecases/onboarding_usecases.dart';

part 'splash_state.dart';

/// Decides where the app starts: restores the session, checks onboarding and
/// keeps the brand moment on screen for at least [minimumDuration].
class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required this._authRepository,
    required this._isOnboardingCompleted,
    this.minimumDuration = const Duration(milliseconds: 1400),
  }) : super(const SplashState());

  final AuthRepository _authRepository;
  final IsOnboardingCompleted _isOnboardingCompleted;
  final Duration minimumDuration;

  Future<void> start() async {
    if (state.destination != null) return;

    final results = await Future.wait<Object?>([
      _authRepository.restoreSession(),
      Future<void>.delayed(minimumDuration),
    ]);
    final session = results.first! as Session;

    final destination = switch (session.status) {
      SessionStatus.authenticated => SplashDestination.home,
      SessionStatus.unauthenticated || SessionStatus.unknown =>
        _isOnboardingCompleted()
            ? SplashDestination.login
            : SplashDestination.onboarding,
    };

    if (!isClosed) {
      emit(SplashState(destination: destination, session: session));
    }
  }
}
