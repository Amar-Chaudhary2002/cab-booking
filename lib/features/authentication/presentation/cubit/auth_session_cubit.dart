import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/session_events.dart';
import '../../../../shared/entities/app_user.dart';
import '../../domain/entities/session.dart';
import '../../domain/repositories/auth_repository.dart';

part 'auth_session_state.dart';

/// App-wide source of truth for who is signed in. The router listens to it
/// to guard routes, so every session change re-evaluates navigation.
class AuthSessionCubit extends Cubit<AuthSessionState> {
  AuthSessionCubit({
    required this._repository,
    required Stream<SessionEvent> sessionEvents,
  }) : super(const AuthSessionState.unknown()) {
    _eventsSubscription = sessionEvents.listen(_onSessionEvent);
  }

  final AuthRepository _repository;
  late final StreamSubscription<SessionEvent> _eventsSubscription;

  /// Called by splash with the restored session.
  void sessionStarted(Session session) =>
      emit(AuthSessionState(session: session));

  /// Called after a successful login or registration.
  void signedIn(AppUser user) =>
      emit(AuthSessionState(session: Session.authenticated(user)));

  Future<void> logout() async {
    if (state.isSigningOut) return;
    emit(AuthSessionState(session: state.session, isSigningOut: true));
    await _repository.logout();
    emit(
      const AuthSessionState(
        session: Session.unauthenticated(),
        signOutReason: SignOutReason.userRequested,
      ),
    );
  }

  Future<void> _onSessionEvent(SessionEvent event) async {
    switch (event) {
      case SessionEvent.expired:
        if (state.status != SessionStatus.authenticated) return;
        await _repository.clearSession();
        emit(
          const AuthSessionState(
            session: Session.unauthenticated(),
            signOutReason: SignOutReason.expired,
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _eventsSubscription.cancel();
    return super.close();
  }
}
