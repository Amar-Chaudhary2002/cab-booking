part of 'auth_session_cubit.dart';

enum SignOutReason { none, userRequested, expired }

class AuthSessionState extends Equatable {
  const AuthSessionState({
    required this.session,
    this.signOutReason = SignOutReason.none,
    this.isSigningOut = false,
  });

  const AuthSessionState.unknown()
    : this(session: const Session(status: SessionStatus.unknown));

  final Session session;
  final SignOutReason signOutReason;
  final bool isSigningOut;

  SessionStatus get status => session.status;
  AppUser? get user => session.user;

  @override
  List<Object?> get props => [session, signOutReason, isSigningOut];
}
