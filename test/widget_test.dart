import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/app.dart';
import 'package:killzone_owner/core/auth/token_store.dart';
import 'package:killzone_owner/core/l10n/fa.dart';

import 'helpers/fake_adapter.dart';
import 'helpers/fonts.dart';
import 'helpers/test_app.dart';

Map<String, Object?> _dashboardJson() => {
  'users': {
    'total': 1234,
    'by_status': {'active': 1200, 'banned': 34},
    'new_last_7_days': 56,
  },
  'rooms': {
    'by_status': {'open': 3, 'finished': 12},
  },
  'wallet_liabilities': {'available': 500000, 'reserved': 25000},
  'deposits': {
    'pending_count': 7,
    'pending_amount': 1500000,
    'approved_last_30_days': 98765432,
  },
  'withdrawals': {'open_count': 2, 'open_amount': 300000},
  'tickets': {'pending': 4, 'open': 9},
  'security': {
    'events_last_24h': {'info': 10, 'warning': 3, 'critical': 1},
    'active_ip_blocks': 5,
    'recent_critical': [
      {
        'type': 'refresh_token_reused',
        'ip': '203.0.113.9',
        'at': '2026-12-07T10:00:00Z',
      },
    ],
  },
  'platform_revenue': {
    'net': 4200000,
    'fees_collected': 4300000,
    'fees_reversed': 100000,
    'settlement_remainders': 17,
  },
  'generated_at': '2026-12-07T10:00:00Z',
};

Future<void> _pumpApp(
  WidgetTester tester, {
  required FakeAdapter adapter,
  required MemoryTokenStore store,
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: testOverrides(adapter: adapter, store: store),
      child: const OwnerApp(),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Error labels appear one post-frame callback after the field state changes.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('login validates required fields locally', (tester) async {
    final adapter = FakeAdapter((o) async => FakeResponse.ok(null));
    await _pumpApp(tester, adapter: adapter, store: MemoryTokenStore());

    expect(find.text(S.loginTitle), findsOneWidget);
    expect(find.text(S.vRequired), findsNothing);

    await tester.tap(find.text(S.login));
    await _frames(tester);
    expect(find.text(S.vRequired), findsNWidgets(2));
    expect(adapter.requests, isEmpty);

    await tester.enterText(find.byType(EditableText).first, 'owner');
    await tester.tap(find.text(S.login));
    await _frames(tester);
    expect(find.text(S.vRequired), findsOneWidget);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('login shows server validation errors', (tester) async {
    final adapter = FakeAdapter(
      (o) async => FakeResponse.error(
        401,
        'invalid_credentials',
        message: 'نام کاربری یا رمز عبور نادرست است.',
      ),
    );
    await _pumpApp(tester, adapter: adapter, store: MemoryTokenStore());

    await tester.enterText(find.byType(EditableText).at(0), 'owner');
    await tester.enterText(find.byType(EditableText).at(1), 'wrong-pass');
    await tester.tap(find.text(S.login));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(adapter.to('/admin/auth/login'), hasLength(1));
    final body = adapter.to('/admin/auth/login').single.data as Map;
    expect(body['username'], 'owner');
    expect(body['password'], 'wrong-pass');
    expect(find.text('نام کاربری یا رمز عبور نادرست است.'), findsOneWidget);
  });

  testWidgets('dashboard renders Persian figures', (tester) async {
    final adapter = FakeAdapter((o) async {
      if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
      if (o.path.endsWith('/owner/dashboard')) {
        return FakeResponse.ok(_dashboardJson());
      }
      return FakeResponse.error(404, 'not_found');
    });
    await _pumpApp(
      tester,
      adapter: adapter,
      store: MemoryTokenStore(
        initial: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
      ),
    );

    expect(adapter.to('/owner/dashboard'), hasLength(1));
    expect(find.text(S.dashboardTitle), findsWidgets);
    expect(find.text(S.dashUsersTotal), findsOneWidget);
    expect(find.text('۱٬۲۳۴'), findsOneWidget);
    expect(find.text('۵۰۰٬۰۰۰ تومان'), findsOneWidget);
    expect(find.text('۹۸٬۷۶۵٬۴۳۲ تومان'), findsOneWidget);
    expect(find.text('refresh_token_reused'), findsOneWidget);
    expect(find.text('۱۶ آذر ۱۴۰۵، ساعت ۱۳:۳۰'), findsOneWidget);
    expect(find.textContaining('1234'), findsNothing);
  });
}
