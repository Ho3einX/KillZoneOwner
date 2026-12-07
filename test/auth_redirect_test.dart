import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/core/api/api_exception.dart';
import 'package:killzone_owner/core/auth/token_store.dart';
import 'package:killzone_owner/core/l10n/fa.dart';
import 'package:killzone_owner/core/router/app_router.dart';
import 'package:killzone_owner/core/router/routes.dart';
import 'package:killzone_owner/features/auth/application/auth_controller.dart';
import 'package:killzone_owner/features/auth/data/staff_account.dart';

import 'helpers/fake_adapter.dart';
import 'helpers/test_app.dart';

StaffAccount _account({String type = 'owner', bool mustChange = false}) =>
    StaffAccount.fromJson(
      staffJson(type: type, mustChangePassword: mustChange),
    );

Future<void> _settle(ProviderContainer c) async {
  for (var i = 0; i < 20; i++) {
    final s = c.read(authControllerProvider);
    if (s is! AuthBooting) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  group('authRedirect', () {
    test('booting / boot failure stay on the splash screen', () {
      expect(
        authRedirect(const AuthBooting(), Routes.dashboard),
        Routes.splash,
      );
      expect(authRedirect(const AuthBooting(), Routes.splash), isNull);
      expect(
        authRedirect(
          const AuthBootFailed(ApiException.network()),
          Routes.staff,
        ),
        Routes.splash,
      );
    });

    test('unauthenticated users are sent to login', () {
      const out = AuthSignedOut();
      expect(authRedirect(out, Routes.dashboard), Routes.login);
      expect(authRedirect(out, Routes.admin('x')), Routes.login);
      expect(authRedirect(out, Routes.splash), Routes.login);
      expect(authRedirect(out, Routes.forcePassword), Routes.login);
      expect(authRedirect(out, Routes.login), isNull);
    });

    test('must_change_password pins the user to the force-password page', () {
      final s = AuthSignedIn(_account(), mustChangePassword: true);
      expect(authRedirect(s, Routes.dashboard), Routes.forcePassword);
      expect(authRedirect(s, Routes.login), Routes.forcePassword);
      expect(authRedirect(s, Routes.settings), Routes.forcePassword);
      expect(authRedirect(s, Routes.forcePassword), isNull);
    });

    test('signed-in owners leave public pages for the dashboard', () {
      final s = AuthSignedIn(_account());
      expect(authRedirect(s, Routes.login), Routes.dashboard);
      expect(authRedirect(s, Routes.splash), Routes.dashboard);
      expect(authRedirect(s, Routes.forcePassword), Routes.dashboard);
      expect(authRedirect(s, Routes.dashboard), isNull);
      expect(authRedirect(s, Routes.rankTiers), isNull);
    });

    test('admin-not-owner sign-out lands on login with the reason', () {
      const s = AuthSignedOut(S.errNotOwner);
      expect(authRedirect(s, Routes.dashboard), Routes.login);
      expect(authRedirect(s, Routes.login), isNull);
    });
  });

  group('AuthController', () {
    late FakeAdapter adapter;

    ProviderContainer container(MemoryTokenStore store) {
      final c = ProviderContainer(
        overrides: testOverrides(adapter: adapter, store: store),
      );
      addTearDown(c.dispose);
      return c;
    }

    test('restore without tokens signs out', () async {
      adapter = FakeAdapter((o) async => FakeResponse.ok(null));
      final c = container(MemoryTokenStore());
      c.read(authControllerProvider);
      await _settle(c);
      expect(c.read(authControllerProvider), isA<AuthSignedOut>());
      expect(adapter.requests, isEmpty);
    });

    test('restore of an admin (non-owner) session signs out', () async {
      adapter = FakeAdapter(
        (o) async => FakeResponse.ok(staffJson(type: 'admin')),
      );
      final store = MemoryTokenStore(
        initial: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
      );
      final c = container(store);
      c.read(authControllerProvider);
      await _settle(c);
      final s = c.read(authControllerProvider);
      expect(s, isA<AuthSignedOut>());
      expect((s as AuthSignedOut).message, S.errNotOwner);
      expect(await store.read(), isNull);
    });

    test('restore honours must_change_password from /admin/me', () async {
      adapter = FakeAdapter(
        (o) async => FakeResponse.ok(staffJson(mustChangePassword: true)),
      );
      final c = container(
        MemoryTokenStore(
          initial: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
        ),
      );
      c.read(authControllerProvider);
      await _settle(c);
      final s = c.read(authControllerProvider);
      expect(s, isA<AuthSignedIn>());
      expect((s as AuthSignedIn).mustChangePassword, isTrue);
      expect(authRedirect(s, Routes.dashboard), Routes.forcePassword);
    });

    test('login with an admin account is rejected and logged out', () async {
      adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/auth/login')) {
          return FakeResponse.ok({
            'tokens': tokensJson('a1', 'r1'),
            'account': {
              'id': '01JADMIN',
              'username': 'mod',
              'type': 'admin',
              'must_change_password': false,
              'permissions': ['users.view'],
            },
          });
        }
        return FakeResponse.ok(null);
      });
      final store = MemoryTokenStore();
      final c = container(store);
      c.read(authControllerProvider);
      await _settle(c);
      await expectLater(
        c.read(authControllerProvider.notifier).login('mod', 'secret'),
        throwsA(isA<NotOwnerException>()),
      );
      expect(await store.read(), isNull);
      expect(adapter.to('/admin/auth/logout'), hasLength(1));
      expect(c.read(authControllerProvider), isA<AuthSignedOut>());
    });

    test('PasswordChangeRequired event flips the signed-in state', () async {
      var calls = 0;
      adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        calls++;
        return FakeResponse.error(403, 'must_change_password');
      });
      final c = container(
        MemoryTokenStore(
          initial: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
        ),
      );
      c.read(authControllerProvider);
      await _settle(c);
      expect(
        (c.read(authControllerProvider) as AuthSignedIn).mustChangePassword,
        isFalse,
      );
      await expectLater(
        c.read(authRepositoryProvider).logout(),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(
        (c.read(authControllerProvider) as AuthSignedIn).mustChangePassword,
        isTrue,
      );
    });
  });
}
