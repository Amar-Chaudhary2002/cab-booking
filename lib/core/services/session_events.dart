import 'dart:async';

enum SessionEvent {
  /// The server rejected the current token. The auth feature reacts by
  /// clearing the session and the router guard redirects to login.
  expired,
}

/// Decouples the network layer (which detects 401s) from the authentication
/// feature (which owns session state).
class SessionEvents {
  final StreamController<SessionEvent> _controller =
      StreamController<SessionEvent>.broadcast();

  Stream<SessionEvent> get stream => _controller.stream;

  void emit(SessionEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> dispose() => _controller.close();
}
