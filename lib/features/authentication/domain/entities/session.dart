import 'package:equatable/equatable.dart';

import '../../../../shared/entities/app_user.dart';

enum SessionStatus {
  /// Not determined yet (app start-up).
  unknown,
  unauthenticated,
  authenticated,
}

class Session extends Equatable {
  const Session({required this.status, this.user});

  const Session.unauthenticated() : this(status: SessionStatus.unauthenticated);

  const Session.authenticated(AppUser user)
    : this(status: SessionStatus.authenticated, user: user);

  final SessionStatus status;
  final AppUser? user;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  @override
  List<Object?> get props => [status, user];
}
