@Tags(['shots'])
library;

// Renders every screen of the console with fake API data, on a phone and on a
// tablet, plus "keyboard open" variants, into PNGs for design review.
// Run: flutter test tool/shots_test.dart   (images land in build/shots/)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/app.dart';
import 'package:killzone_owner/core/auth/token_store.dart';
import 'package:killzone_owner/core/router/app_router.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../test/helpers/fake_adapter.dart';
import '../test/helpers/fonts.dart';
import '../test/helpers/test_app.dart';

final _out = Platform.environment['KZ_SHOT_DIR'] ?? 'build/shots';
final _boundary = GlobalKey();

String _ago(Duration d) => DateTime.now().toUtc().subtract(d).toIso8601String();
String _in(Duration d) => DateTime.now().toUtc().add(d).toIso8601String();

Map<String, Object?> _page(
  List<Object?> items, {
  int total = 0,
  int pages = 1,
}) => {
  'items': items,
  'pagination': {
    'page': 1,
    'per_page': 20,
    'total': total == 0 ? items.length : total,
    'total_pages': pages,
  },
};

Map<String, Object?> _admin(
  String id,
  String user, {
  String status = 'active',
  String? role = 'پشتیبانی',
}) => {
  'id': id,
  'username': user,
  'email': '$user@killzone.ir',
  'type': 'admin',
  'status': status,
  'role': role == null ? null : {'id': 2, 'name': role, 'slug': 'support'},
  'permissions': ['tickets.view', 'tickets.reply', 'users.view'],
  'must_change_password': user == 'reza.k',
  'last_login_at': _ago(const Duration(hours: 3)),
  'created_at': _ago(const Duration(days: 40)),
};

Future<FakeResponse> _handler(dynamic o) async {
  final String p = o.path as String;
  if (p.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
  if (p.endsWith('/owner/dashboard')) {
    return FakeResponse.ok({
      'users': {
        'total': 12840,
        'by_status': {
          'active': 12110,
          'temporarily_suspended': 420,
          'banned': 230,
          'pending_review': 80,
        },
        'new_last_7_days': 386,
      },
      'rooms': {
        'by_status': {'open': 14, 'in_progress': 6, 'finished': 212},
      },
      'wallet_liabilities': {'available': 482500000, 'reserved': 31200000},
      'deposits': {
        'pending_count': 7,
        'pending_amount': 15400000,
        'approved_last_30_days': 987650000,
      },
      'withdrawals': {'open_count': 3, 'open_amount': 8200000},
      'tickets': {'pending': 4, 'open': 19},
      'security': {
        'events_last_24h': {'info': 128, 'warning': 9, 'critical': 1},
        'active_ip_blocks': 5,
        'recent_critical': [
          {
            'type': 'refresh_token_reused',
            'ip': '203.0.113.9',
            'at': _ago(const Duration(hours: 2)),
          },
        ],
      },
      'platform_revenue': {
        'net': 42000000,
        'fees_collected': 43100000,
        'fees_reversed': 1100000,
        'settlement_remainders': 17,
      },
      'generated_at': _ago(const Duration(minutes: 1)),
    });
  }
  if (RegExp(r'/owner/admins/[^/]+$').hasMatch(p)) {
    return FakeResponse.ok(_admin('a1', 'sara.m'));
  }
  if (p.endsWith('/owner/admins')) {
    return FakeResponse.ok(
      _page(
        [
          _admin('a1', 'sara.m'),
          _admin('a2', 'reza.k', role: 'مالی'),
          _admin('a3', 'ali.h', role: null),
          _admin('a4', 'mina.t', status: 'disabled'),
        ],
        total: 24,
        pages: 2,
      ),
    );
  }
  if (p.endsWith('/owner/roles')) {
    return FakeResponse.ok({
      'items': [
        {
          'id': 1,
          'name': 'مدیر ارشد',
          'slug': 'super',
          'is_builtin': true,
          'permissions': ['users.view', 'users.manage', 'tickets.view'],
          'admins_count': 2,
        },
        {
          'id': 2,
          'name': 'پشتیبانی',
          'slug': 'support',
          'is_builtin': false,
          'permissions': ['tickets.view', 'tickets.reply'],
          'admins_count': 5,
        },
      ],
    });
  }
  if (p.endsWith('/owner/permissions')) {
    return FakeResponse.ok({
      'items': [
        {'code': 'users.view', 'module': 'users', 'owner_only': false},
        {'code': 'users.manage', 'module': 'users', 'owner_only': false},
        {'code': 'tickets.view', 'module': 'tickets', 'owner_only': false},
        {'code': 'tickets.reply', 'module': 'tickets', 'owner_only': false},
        {'code': 'settings.manage', 'module': 'settings', 'owner_only': true},
      ],
    });
  }
  if (p.endsWith('/owner/ip-blocks')) {
    return FakeResponse.ok(
      _page([
        {
          'id': 1,
          'ip': '203.0.113.9',
          'reason': 'تلاش‌های مکرر ورود ناموفق',
          'source': 'auto',
          'active': true,
          'permanent': false,
          'expires_at': _in(const Duration(hours: 20)),
          'created_at': _ago(const Duration(hours: 4)),
        },
        {
          'id': 2,
          'ip': '198.51.100.50',
          'reason': 'اسپم در گفت‌وگوی روم',
          'source': 'manual',
          'active': true,
          'permanent': true,
          'created_at': _ago(const Duration(days: 2)),
        },
      ]),
    );
  }
  if (p.endsWith('/owner/sessions')) {
    return FakeResponse.ok(
      _page([
        {
          'id': 's1',
          'current': true,
          'device_name': 'Galaxy S24',
          'os': 'Android',
          'os_version': '15',
          'app_version': '1.4.0',
          'ip': '5.120.33.10',
          'last_ip': '5.120.33.10',
          'login_at': _ago(const Duration(days: 3)),
          'last_active_at': _ago(const Duration(minutes: 5)),
        },
      ]),
    );
  }
  if (p.endsWith('/owner/settings')) {
    return FakeResponse.ok({
      'app': {
        'values': {'name': 'کیل‌زون', 'support_email': 'help@killzone.ir'},
        'sensitive': false,
      },
      'maintenance': {
        'values': {'enabled': false},
        'sensitive': false,
      },
      'otp': {
        'values': {'ttl_seconds': 120, 'max_attempts': 5},
        'sensitive': false,
      },
      'smtp': {
        'values': {'host': 'smtp.example.com'},
        'sensitive': true,
      },
    });
  }
  if (p.endsWith('/owner/settings/admin_security')) {
    return FakeResponse.ok({
      'group': 'admin_security',
      'values': {
        'max_failures': 5,
        'failure_window_seconds': 900,
        'lockout_base_seconds': 60,
        'lockout_max_seconds': 3600,
        'allow_self_password_change': true,
      },
      'sensitive': false,
    });
  }
  if (p.endsWith('/owner/modules')) {
    return FakeResponse.ok({
      'group': 'modules',
      'values': {
        'rooms': true,
        'wallet': true,
        'tickets': true,
        'rankings': false,
      },
      'sensitive': true,
    });
  }
  if (p.endsWith('/rankings/tiers')) {
    return FakeResponse.ok({
      'items': [
        {
          'id': 1,
          'name': 'برنز',
          'min_score': 0,
          'max_score': 999,
          'leaderboard_size': 30,
        },
        {
          'id': 2,
          'name': 'نقره',
          'min_score': 999,
          'max_score': 2499,
          'leaderboard_size': 30,
        },
        {
          'id': 3,
          'name': 'طلا',
          'min_score': 2499,
          'max_score': null,
          'leaderboard_size': 50,
        },
      ],
    });
  }
  if (p.endsWith('/owner/seasons/config')) {
    return FakeResponse.ok({
      'id': 7,
      'number': 7,
      'name': 'فصل ۷',
      'status': 'active',
      'starts_at': _ago(const Duration(days: 18)),
      'ends_at': _in(const Duration(days: 12)),
      'seconds_remaining': 12 * 86400,
      'length_days': 30,
      'auto_rollover': true,
    });
  }
  if (p.endsWith('/owner/ticket-categories')) {
    return FakeResponse.ok({
      'items': [
        {
          'id': 1,
          'code': 'payment',
          'name': 'مشکلات پرداخت',
          'active': true,
          'sort_order': 1,
        },
        {
          'id': 2,
          'code': 'account',
          'name': 'حساب کاربری',
          'active': true,
          'sort_order': 2,
        },
        {
          'id': 3,
          'code': 'report',
          'name': 'گزارش تخلف',
          'active': false,
          'sort_order': 3,
        },
      ],
    });
  }
  if (p.endsWith('/admin/app-releases')) {
    return FakeResponse.ok(
      _page([
        {
          'id': 'r2',
          'platform': 'android',
          'version_name': '1.5.0',
          'build_number': 15,
          'is_mandatory': false,
          'release_notes': 'حالت تیمی جدید',
          'download_url': 'https://dl.killzone.ir/1.5.0.apk',
          'published': true,
          'published_at': _ago(const Duration(days: 1)),
        },
        {
          'id': 'r1',
          'platform': 'android',
          'version_name': '1.4.0',
          'build_number': 14,
          'is_mandatory': true,
          'release_notes': 'رفع اشکال‌های امنیتی',
          'download_url': 'https://dl.killzone.ir/1.4.0.apk',
          'published': true,
          'published_at': _ago(const Duration(days: 20)),
        },
      ]),
    );
  }
  return FakeResponse.ok(null);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _snap(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundary),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<ProviderContainer> _boot(
  WidgetTester tester,
  Size size, {
  bool signedIn = true,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 47 * 2, bottom: 34 * 2);
  addTearDown(tester.view.reset);
  final store = MemoryTokenStore(
    initial: signedIn
        ? const AuthTokens(accessToken: 'a', refreshToken: 'r')
        : null,
  );
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProviderScope(
        retry: (_, _) => null,
        overrides: testOverrides(adapter: FakeAdapter(_handler), store: store),
        child: const OwnerApp(),
      ),
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(OwnerApp)));
}

Future<void> _keyboard(WidgetTester tester, {required bool open}) async {
  tester.view.viewInsets = open
      ? const FakeViewPadding(bottom: 336 * 2)
      : FakeViewPadding.zero;
  await _settle(tester);
}

const _phone = Size(390, 844);
const _tablet = Size(1180, 820);

const _routes = {
  'dashboard': '/dashboard',
  'staff': '/staff',
  'admin': '/staff/admins/a1',
  'role': '/staff/roles/2',
  'security': '/security',
  'settings': '/settings',
  'settings_group': '/settings/groups/admin_security',
  'modules': '/settings/modules',
  'tools': '/settings/tools',
  'more': '/more',
  'profile': '/more/profile',
  'tiers': '/more/rank-tiers',
  'seasons': '/more/seasons',
  'categories': '/more/ticket-categories',
  'releases': '/more/app-releases',
  'password': '/more/change-password',
};

void main() {
  setUpAll(() async {
    await loadAppFonts();
    final icons = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(
        rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
      );
    await icons.load();
  });

  for (final (label, size) in [('phone', _phone), ('tablet', _tablet)]) {
    for (final e in _routes.entries) {
      testWidgets('$label ${e.key}', (tester) async {
        final c = await _boot(tester, size);
        c.read(appRouterProvider).go(e.value);
        await _settle(tester);
        await _snap(tester, '${label}_${e.key}');
      });
    }

    testWidgets('$label login', (tester) async {
      await _boot(tester, size, signedIn: false);
      await _snap(tester, '${label}_login');
      await tester.showKeyboard(find.byType(EditableText).first);
      await _keyboard(tester, open: true);
      await _snap(tester, '${label}_login_keyboard');
    });
  }

  testWidgets('phone keyboard: change password', (tester) async {
    final c = await _boot(tester, _phone);
    c.read(appRouterProvider).go('/more/change-password');
    await _settle(tester);
    await tester.showKeyboard(find.byType(EditableText).at(2));
    await _keyboard(tester, open: true);
    await _snap(tester, 'phone_password_keyboard');
  });

  testWidgets('phone keyboard: create admin sheet', (tester) async {
    final c = await _boot(tester, _phone);
    c.read(appRouterProvider).go('/staff');
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('افزودن مدیر').first);
    await _settle(tester);
    await _snap(tester, 'phone_sheet');
    await _keyboard(tester, open: true);
    await _snap(tester, 'phone_sheet_keyboard');
  });

  testWidgets('phone keyboard: block ip sheet', (tester) async {
    final c = await _boot(tester, _phone);
    c.read(appRouterProvider).go('/security');
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('مسدود کردن IP').first);
    await _settle(tester);
    await _keyboard(tester, open: true);
    await _snap(tester, 'phone_ipsheet_keyboard');
  });

  testWidgets('phone keyboard: settings group', (tester) async {
    final c = await _boot(tester, _phone);
    c.read(appRouterProvider).go('/settings/groups/admin_security');
    await _settle(tester);
    await tester.showKeyboard(find.byType(EditableText).at(3));
    await _keyboard(tester, open: true);
    await _snap(tester, 'phone_settings_keyboard');
  });
}
