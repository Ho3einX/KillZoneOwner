import 'dart:async';

/// Session-level events raised by the HTTP layer and consumed by the auth
/// controller (which then redirects the router).
sealed class SessionEvent {
  const SessionEvent();
}

/// The session can no longer be used (refresh failed / revoked / banned).
class SessionEnded extends SessionEvent {
  const SessionEnded(this.message);

  /// Persian reason, usually the server message.
  final String message;
}

/// The API answered `403 must_change_password`.
class PasswordChangeRequired extends SessionEvent {
  const PasswordChangeRequired();
}

/// Broadcast bus for [SessionEvent]s.
class SessionEventBus {
  final _controller = StreamController<SessionEvent>.broadcast();

  Stream<SessionEvent> get stream => _controller.stream;

  void emit(SessionEvent event) {
    if (!_controller.isClosed) _controller.add(event);
  }

  Future<void> dispose() => _controller.close();
}
