import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/session_events.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/providers.dart';
import '../data/auth_repository.dart';
import '../data/staff_account.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

/// Authentication state of the Owner app.
sealed class AuthState {
  const AuthState();
}

/// Restoring a stored session on startup.
class AuthBooting extends AuthState {
  const AuthBooting();
}

/// A stored session exists but could not be verified (e.g. offline).
class AuthBootFailed extends AuthState {
  const AuthBootFailed(this.error);
  final ApiException error;
}

/// No session. [message] explains why the user was signed out, if relevant.
class AuthSignedOut extends AuthState {
  const AuthSignedOut([this.message]);
  final String? message;
}

/// Signed in as the Owner.
class AuthSignedIn extends AuthState {
  const AuthSignedIn(this.account, {this.mustChangePassword = false});
  final StaffAccount account;

  /// The API requires a password change before anything else.
  final bool mustChangePassword;

  AuthSignedIn copyWith({StaffAccount? account, bool? mustChangePassword}) =>
      AuthSignedIn(
        account ?? this.account,
        mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      );
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Owns the session lifecycle: restore, login, logout, forced password change
/// and reactions to [SessionEvent]s raised by the HTTP layer.
class AuthController extends Notifier<AuthState> {
  StreamSubscription<SessionEvent>? _sub;

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    _sub = ref.read(sessionEventsProvider).stream.listen(_onSessionEvent);
    ref.onDispose(() => _sub?.cancel());
    Future.microtask(restore);
    return const AuthBooting();
  }

  void _onSessionEvent(SessionEvent event) {
    switch (event) {
      case SessionEnded(:final message):
        if (state is! AuthSignedOut) state = AuthSignedOut(message);
      case PasswordChangeRequired():
        final s = state;
        if (s is AuthSignedIn && !s.mustChangePassword) {
          state = s.copyWith(mustChangePassword: true);
        }
    }
  }

  /// Restores a stored session by calling `GET /admin/me`.
  Future<void> restore() async {
    state = const AuthBooting();
    final tokens = await ref.read(tokenStoreProvider).read();
    if (tokens == null) {
      state = const AuthSignedOut();
      return;
    }
    try {
      final me = await _repo.me();
      if (!me.isOwner) {
        await _endLocalSession();
        state = const AuthSignedOut(S.errNotOwner);
        return;
      }
      state = AuthSignedIn(me, mustChangePassword: me.mustChangePassword);
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.isForbidden) {
        await ref.read(tokenStoreProvider).clear();
        state = AuthSignedOut(e.message);
      } else {
        state = AuthBootFailed(e);
      }
    }
  }

  /// Signs in with `POST /admin/auth/login`. Only Owner accounts are accepted;
  /// a successful admin login is immediately logged out again.
  ///
  /// Throws [ApiException] (server/validation/network errors) or
  /// [NotOwnerException].
  Future<void> login(String username, String password) async {
    final store = ref.read(tokenStoreProvider);
    final result = await _repo.login(username, password);
    await store.write(result.tokens);
    if (result.account.type != 'owner') {
      await _endRemoteSession();
      throw const NotOwnerException();
    }
    try {
      final me = await _repo.me();
      state = AuthSignedIn(
        me,
        mustChangePassword:
            me.mustChangePassword || result.account.mustChangePassword,
      );
    } on ApiException catch (e) {
      if (e.code == 'must_change_password') {
        state = AuthSignedIn(
          _fallbackAccount(result.account),
          mustChangePassword: true,
        );
        return;
      }
      await store.clear();
      rethrow;
    }
  }

  StaffAccount _fallbackAccount(LoginAccount a) => StaffAccount(
    id: a.id,
    username: a.username,
    email: null,
    type: a.type,
    status: 'active',
    role: null,
    permissions: a.permissions,
    mustChangePassword: a.mustChangePassword,
    lastLoginAt: null,
    createdAt: null,
  );

  /// Changes the password via `POST /admin/auth/change-password` and reloads
  /// the profile. Returns the server's success message.
  Future<String> changePassword(String current, String next) async {
    final res = await _repo.changePassword(
      currentPassword: current,
      newPassword: next,
    );
    try {
      final me = await _repo.me();
      state = AuthSignedIn(me, mustChangePassword: me.mustChangePassword);
    } on ApiException {
      final s = state;
      if (s is AuthSignedIn) state = s.copyWith(mustChangePassword: false);
    }
    return res.message;
  }

  /// Reloads `GET /admin/me` into the state.
  Future<void> reloadProfile() async {
    final me = await _repo.me();
    final s = state;
    if (s is AuthSignedIn) {
      state = s.copyWith(
        account: me,
        mustChangePassword: me.mustChangePassword,
      );
    }
  }

  /// Logs out this device (`POST /admin/auth/logout`) and clears tokens.
  Future<void> logout() async {
    await _endRemoteSession();
    state = const AuthSignedOut();
  }

  Future<void> _endRemoteSession() async {
    try {
      await _repo.logout();
    } on ApiException {
      // Best effort: the local session is cleared regardless.
    }
    await _endLocalSession();
  }

  Future<void> _endLocalSession() => ref.read(tokenStoreProvider).clear();
}

/// Raised when valid credentials belong to a non-Owner account.
class NotOwnerException implements Exception {
  const NotOwnerException();
  String get message => S.errNotOwner;
}
