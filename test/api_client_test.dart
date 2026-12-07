import 'dart:async';

import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/core/api/api_client.dart';
import 'package:killzone_owner/core/api/api_envelope.dart';
import 'package:killzone_owner/core/api/api_exception.dart';
import 'package:killzone_owner/core/api/session_events.dart';
import 'package:killzone_owner/core/auth/token_store.dart';

import 'helpers/fake_adapter.dart';

const _base = 'https://api.test/api/v1';

({
  ApiClient client,
  FakeAdapter adapter,
  MemoryTokenStore store,
  List<SessionEvent> events,
})
_setup(FakeHandler handler, {AuthTokens? initial}) {
  final adapter = FakeAdapter(handler);
  final store = MemoryTokenStore(initial: initial);
  final bus = SessionEventBus();
  final events = <SessionEvent>[];
  bus.stream.listen(events.add);
  final client = ApiClient(
    tokenStore: store,
    events: bus,
    baseUrl: _base,
    adapter: adapter,
  );
  return (client: client, adapter: adapter, store: store, events: events);
}

const _oldTokens = AuthTokens(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);

String? _auth(RequestOptions o) => o.headers['Authorization'] as String?;

void main() {
  group('envelope parsing', () {
    test('recognises envelopes and normalises errors', () {
      expect(ApiClient.parseEnvelope({'foo': 1}), isNull);
      expect(ApiClient.parseEnvelope('<html>'), isNull);
      expect(ApiClient.parseEnvelope({'success': 'yes'}), isNull);

      final env = ApiClient.parseEnvelope({
        'success': false,
        'message': 'اطلاعات نامعتبر است.',
        'data': null,
        'errors': {
          'username': ['نام کاربری الزامی است.'],
          'password': 'کوتاه است.',
          'ignored': null,
        },
        'code': 'validation_failed',
        'request_id': 'abc',
      })!;
      expect(env.success, isFalse);
      expect(env.code, 'validation_failed');
      expect(env.requestId, 'abc');
      expect(env.errors, {
        'username': ['نام کاربری الزامی است.'],
        'password': ['کوتاه است.'],
      });
      expect(env.dataMap, isEmpty);
    });

    test('ApiEnvelope.dataMap returns the object payload', () {
      final env = ApiEnvelope.fromJson({
        'success': true,
        'data': {'a': 1},
      });
      expect(env.dataMap, {'a': 1});
      expect(env.message, '');
    });

    test('successful request returns parsed data and message', () async {
      final s = _setup(
        (o) async => FakeResponse.ok({'value': 42}, message: 'باشه'),
        initial: _oldTokens,
      );
      final res = await s.client.get(
        '/owner/dashboard',
        parse: (d) => (d! as Map)['value'] as int,
      );
      expect(res.data, 42);
      expect(res.message, 'باشه');
      final req = s.adapter.requests.single;
      expect(_auth(req), 'Bearer access-1');
      expect(req.headers['X-Device-Id'], 'test-device-0001');
      expect(req.headers['X-Digits'], 'fa');
    });

    test('validation error carries field errors and code', () async {
      final s = _setup(
        (o) async => FakeResponse.error(
          422,
          'validation_failed',
          message: 'اطلاعات نامعتبر است.',
          errors: {
            'name': ['نام الزامی است.'],
          },
        ),
        initial: _oldTokens,
      );
      final err = await s.client
          .post('/owner/roles', body: const {}, parse: (d) => d)
          .then<ApiException?>(
            (_) => null,
            onError: (Object e) => e as ApiException,
          );
      expect(err, isNotNull);
      expect(err!.kind, ApiErrorKind.server);
      expect(err.statusCode, 422);
      expect(err.isValidation, isTrue);
      expect(err.message, 'اطلاعات نامعتبر است.');
      expect(err.fieldError('name'), 'نام الزامی است.');
      expect(err.fieldError('missing'), isNull);
      expect(err.requestId, 'req-test');
    });

    test('429 exposes Retry-After and is retryable', () async {
      final s = _setup(
        (o) async => FakeResponse.error(
          429,
          'rate_limited',
          headers: const {'retry-after': '30'},
        ),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(
          isA<ApiException>()
              .having((e) => e.retryAfter, 'retryAfter', 30)
              .having((e) => e.isRetryable, 'isRetryable', true),
        ),
      );
    });

    test('non-envelope 500 maps to a server error', () async {
      final s = _setup(
        (o) async => const FakeResponse(500, '<html>oops</html>'),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 500)
              .having((e) => e.kind, 'kind', ApiErrorKind.server),
        ),
      );
    });

    test('200 with success=false is treated as an error', () async {
      final s = _setup(
        (o) async => FakeResponse(
          200,
          FakeResponse.envelope(success: false, message: 'نه', code: 'x'),
        ),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'x')),
      );
    });

    test('a non-envelope 200 body is a bad response', () async {
      final s = _setup(
        (o) async => const FakeResponse(200, {'hello': 'world'}),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.badResponse,
          ),
        ),
      );
    });

    test('403 must_change_password emits PasswordChangeRequired', () async {
      final s = _setup(
        (o) async => FakeResponse.error(403, 'must_change_password'),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(s.events.single, isA<PasswordChangeRequired>());
      expect(await s.store.read(), isNotNull);
    });
  });

  group('token refresh', () {
    test('401 token_expired → refresh → retry once', () async {
      final s = _setup((o) async {
        if (o.path.endsWith('/admin/auth/refresh')) {
          return FakeResponse.ok({
            'tokens': tokensJson('access-2', 'refresh-2'),
          });
        }
        return _auth(o) == 'Bearer access-2'
            ? FakeResponse.ok({'ok': true})
            : FakeResponse.error(401, 'token_expired');
      }, initial: _oldTokens);

      final res = await s.client.get('/owner/dashboard', parse: (d) => d);
      expect(res.data, {'ok': true});

      final paths = s.adapter.requests.map((r) => r.path).toList();
      expect(paths, [
        '/owner/dashboard',
        '/admin/auth/refresh',
        '/owner/dashboard',
      ]);
      final refresh = s.adapter.to('/admin/auth/refresh').single;
      expect((refresh.data as Map)['refresh_token'], 'refresh-1');
      expect(_auth(refresh), isNull);

      final stored = (await s.store.read())!;
      expect(stored.accessToken, 'access-2');
      expect(stored.refreshToken, 'refresh-2');
      expect(s.events, isEmpty);
    });

    test('a second 401 after the retry does not refresh again', () async {
      final s = _setup((o) async {
        if (o.path.endsWith('/admin/auth/refresh')) {
          return FakeResponse.ok({
            'tokens': tokensJson('access-2', 'refresh-2'),
          });
        }
        return FakeResponse.error(401, 'token_expired');
      }, initial: _oldTokens);

      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 's', 401)),
      );
      expect(s.adapter.to('/admin/auth/refresh'), hasLength(1));
      expect(s.adapter.to('/owner/dashboard'), hasLength(2));
      await Future<void>.delayed(Duration.zero);
      expect(s.events.whereType<SessionEnded>(), isNotEmpty);
      expect(await s.store.read(), isNull);
    });

    test('two concurrent 401s share a single refresh (rotation)', () async {
      final refreshGate = Completer<void>();
      var dashboardHits = 0;
      final s = _setup((o) async {
        if (o.path.endsWith('/admin/auth/refresh')) {
          await refreshGate.future;
          return FakeResponse.ok({
            'tokens': tokensJson('access-2', 'refresh-2'),
          });
        }
        if (_auth(o) == 'Bearer access-2') {
          return FakeResponse.ok({'path': o.path});
        }
        dashboardHits++;
        if (dashboardHits == 2) {
          // Both requests have been rejected; let the refresh complete.
          Future<void>.delayed(
            const Duration(milliseconds: 20),
            refreshGate.complete,
          );
        }
        return FakeResponse.error(401, 'token_expired');
      }, initial: _oldTokens);

      final results = await Future.wait([
        s.client.get('/owner/dashboard', parse: (d) => d),
        s.client.get('/owner/admins', parse: (d) => d),
      ]);
      expect(results.map((r) => (r.data! as Map)['path']), [
        '/owner/dashboard',
        '/owner/admins',
      ]);

      final refreshes = s.adapter.to('/admin/auth/refresh');
      expect(refreshes, hasLength(1));
      expect((refreshes.single.data as Map)['refresh_token'], 'refresh-1');
      expect((await s.store.read())!.refreshToken, 'refresh-2');
      expect(s.adapter.requests, hasLength(5));
    });

    test('concurrent refreshTokens() calls return the same future', () async {
      final gate = Completer<void>();
      final s = _setup((o) async {
        await gate.future;
        return FakeResponse.ok({'tokens': tokensJson('access-2', 'refresh-2')});
      }, initial: _oldTokens);
      final a = s.client.refreshTokens();
      final b = s.client.refreshTokens();
      gate.complete();
      final ta = await a;
      final tb = await b;
      expect(identical(ta, tb), isTrue);
      expect(s.adapter.requests, hasLength(1));

      // After completion a new call starts a new refresh with the rotated token.
      await s.client.refreshTokens();
      expect(s.adapter.requests, hasLength(2));
      expect(
        (s.adapter.requests.last.data as Map)['refresh_token'],
        'refresh-2',
      );
    });

    test(
      'proactive refresh when the access token is about to expire',
      () async {
        final expiring = AuthTokens(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
          accessExpiresAt: DateTime.now().toUtc().subtract(
            const Duration(seconds: 1),
          ),
        );
        final s = _setup((o) async {
          if (o.path.endsWith('/admin/auth/refresh')) {
            return FakeResponse.ok({
              'tokens': tokensJson('access-2', 'refresh-2'),
            });
          }
          return FakeResponse.ok({'auth': _auth(o)});
        }, initial: expiring);
        final res = await s.client.get('/owner/dashboard', parse: (d) => d);
        expect(res.data, {'auth': 'Bearer access-2'});
        expect(s.adapter.requests.map((r) => r.path), [
          '/admin/auth/refresh',
          '/owner/dashboard',
        ]);
      },
    );

    test('refresh failure ends the session', () async {
      final s = _setup((o) async {
        if (o.path.endsWith('/admin/auth/refresh')) {
          return FakeResponse.error(
            401,
            'refresh_invalid',
            message: 'نشست شما منقضی شده است.',
          );
        }
        return FakeResponse.error(401, 'token_expired');
      }, initial: _oldTokens);

      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'refresh_invalid')
              .having((e) => e.statusCode, 'status', 401),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(await s.store.read(), isNull);
      final ended = s.events.whereType<SessionEnded>().toList();
      expect(ended, hasLength(1));
      expect(ended.single.message, 'نشست شما منقضی شده است.');
      // No replay after a failed refresh.
      expect(s.adapter.to('/owner/dashboard'), hasLength(1));
    });

    test('401 session_revoked ends the session without refreshing', () async {
      final s = _setup(
        (o) async =>
            FakeResponse.error(401, 'session_revoked', message: 'لغو شد'),
        initial: _oldTokens,
      );
      await expectLater(
        s.client.get('/owner/dashboard', parse: (d) => d),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
      expect(s.adapter.to('/admin/auth/refresh'), isEmpty);
      expect(await s.store.read(), isNull);
      expect(s.events.single, isA<SessionEnded>());
    });

    test(
      'unauthenticated requests carry no bearer and never refresh',
      () async {
        final s = _setup(
          (o) async => FakeResponse.error(401, 'invalid_credentials'),
          initial: _oldTokens,
        );
        await expectLater(
          s.client.post(
            '/admin/auth/login',
            authenticated: false,
            body: const {'username': 'a', 'password': 'b'},
            parse: (d) => d,
          ),
          throwsA(isA<ApiException>()),
        );
        expect(s.adapter.requests, hasLength(1));
        expect(_auth(s.adapter.requests.single), isNull);
        expect(await s.store.read(), isNotNull);
      },
    );
  });
}
