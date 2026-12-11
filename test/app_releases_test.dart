import 'package:crypto/crypto.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/app.dart';
import 'package:killzone_owner/core/auth/token_store.dart';
import 'package:killzone_owner/core/l10n/fa.dart';
import 'package:killzone_owner/core/router/app_router.dart';
import 'package:killzone_owner/core/router/routes.dart';
import 'package:killzone_owner/features/app_releases/data/apk_picker.dart';
import 'package:killzone_owner/features/app_releases/data/app_release_repository.dart';
import 'package:killzone_owner/features/app_releases/domain/apk_inspector.dart';

import 'helpers/fake_adapter.dart';
import 'helpers/fake_apk.dart';
import 'helpers/fonts.dart';
import 'helpers/test_app.dart';

Map<String, Object?> _releaseJson({
  String id = 'rel-1',
  int build = 13,
  String version = '1.3.0',
  bool mandatory = false,
  bool published = true,
  int? minBuild,
}) => {
  'id': id,
  'platform': 'android',
  'version_name': version,
  'build_number': build,
  'min_supported_build': minBuild,
  'is_mandatory': mandatory,
  'title': null,
  'release_notes': 'رفع اشکال‌ها',
  'download_url': 'https://dl.example.com/kz-$version.apk',
  'file_size': 1000,
  'sha256': 'a' * 64,
  'published_at': '2026-12-10T10:00:00Z',
  'published': published,
  'archived_at': null,
  'created_at': '2026-12-10T10:00:00Z',
  'updated_at': '2026-12-10T10:00:00Z',
};

Map<String, Object?> _list(List<Map<String, Object?>> items) => {
  'items': items,
  'pagination': {
    'page': 1,
    'per_page': 20,
    'total': items.length,
    'total_pages': 1,
  },
};

class _FakePicker implements ApkPicker {
  _FakePicker(this.result);
  final ApkInfo? result;
  int calls = 0;

  @override
  Future<ApkInfo?> pick() async {
    calls++;
    return result;
  }
}

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _openReleases(
  WidgetTester tester, {
  required FakeAdapter adapter,
  ApkPicker? picker,
}) async {
  tester.view.physicalSize = const Size(1200, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = MemoryTokenStore(
    initial: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...testOverrides(adapter: adapter, store: store),
        if (picker != null) apkPickerProvider.overrideWithValue(picker),
      ],
      child: const OwnerApp(),
    ),
  );
  await _frames(tester);
  final container = ProviderScope.containerOf(
    tester.element(find.byType(OwnerApp)),
  );
  container.read(appRouterProvider).push(Routes.appReleases);
  await _frames(tester);
}

Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(EditableText),
);

void main() {
  group('ApkInspector', () {
    for (final utf8Pool in [true, false]) {
      test('reads package, versionCode and versionName '
          '(${utf8Pool ? 'UTF-8' : 'UTF-16'} string pool)', () async {
        final apk = fakeApk(
          versionCode: 42,
          versionName: '2.1.0-beta+3',
          utf8Pool: utf8Pool,
        );
        final info = await ApkInspector.inspect(
          'kz.apk',
          Stream.fromIterable([apk.sublist(0, 100), apk.sublist(100)]),
        );
        expect(info.packageName, 'ir.killzone.killzone');
        expect(info.versionCode, 42);
        expect(info.versionName, '2.1.0-beta+3');
        expect(info.size, apk.length);
        expect(info.sha256, sha256.convert(apk).toString());
        expect(info.hasManifest, isTrue);
      });
    }

    test('rejects a file that is not a zip', () async {
      expect(
        () => ApkInspector.inspect(
          'x.apk',
          Stream.value('not an apk at all'.codeUnits),
        ),
        throwsA(
          isA<ApkInspectException>().having((e) => e.reason, 'r', 'not_zip'),
        ),
      );
    });
  });

  group('AppReleaseRepository requests', () {
    test('draft omits unset optional fields', () {
      const d = AppReleaseDraft(
        versionName: '1.4.0',
        buildNumber: 14,
        releaseNotes: 'تغییرات',
        downloadUrl: 'https://dl.example.com/a.apk',
      );
      expect(d.toJson(), {
        'platform': 'android',
        'version_name': '1.4.0',
        'build_number': 14,
        'is_mandatory': false,
        'release_notes': 'تغییرات',
        'download_url': 'https://dl.example.com/a.apk',
        'published': true,
      });
    });
  });

  group('AppReleasesScreen', () {
    setUpAll(loadAppFonts);

    testWidgets('lists releases with latest, mandatory and draft labels', (
      tester,
    ) async {
      final adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        if (o.path.endsWith('/admin/app-releases')) {
          return FakeResponse.ok(
            _list([
              _releaseJson(
                id: 'r3',
                build: 15,
                version: '1.5.0',
                published: false,
              ),
              _releaseJson(
                id: 'r2',
                build: 14,
                version: '1.4.0',
                mandatory: true,
              ),
              _releaseJson(id: 'r1', build: 13, version: '1.3.0'),
            ]),
          );
        }
        return FakeResponse.ok(null);
      });
      await _openReleases(tester, adapter: adapter);

      final req = adapter.to('/admin/app-releases').last;
      expect(req.method, 'GET');
      expect(req.queryParameters['per_page'], 20);
      expect(find.textContaining('1.5.0'), findsOneWidget);
      expect(find.text(S.releaseDraft), findsOneWidget);
      expect(find.text(S.releaseMandatory), findsOneWidget);
      // Latest = newest *published* build (14), not the draft (15).
      expect(find.text(S.releaseLatest), findsOneWidget);
    });

    testWidgets('APK pick fills the form and POSTs exactly the API fields', (
      tester,
    ) async {
      final apk = fakeApk(versionCode: 14, versionName: '1.4.0');
      final info = await ApkInspector.inspect(
        'killzone.apk',
        Stream.value(apk),
      );
      final picker = _FakePicker(info);
      final adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        if (o.path.endsWith('/admin/app-releases') && o.method == 'GET') {
          return FakeResponse.ok(_list([_releaseJson(build: 13)]));
        }
        if (o.path.endsWith('/admin/app-releases') && o.method == 'POST') {
          return FakeResponse(
            201,
            FakeResponse.envelope(
              success: true,
              message: 'نسخهٔ جدید برنامه ثبت شد.',
              data: _releaseJson(id: 'new', build: 14, version: '1.4.0'),
            ),
          );
        }
        return FakeResponse.ok(null);
      });
      await _openReleases(tester, adapter: adapter, picker: picker);

      await tester.tap(find.bySemanticsLabel(S.releaseCreate).first);
      await _frames(tester);
      await tester.tap(find.byKey(const ValueKey('release-pick-apk')));
      await _frames(tester);
      expect(picker.calls, 1);
      expect(find.text(S.releaseApkRead), findsOneWidget);

      await tester.enterText(
        _field(S.releaseDownloadUrl),
        'https://dl.example.com/killzone-1.4.0.apk',
      );
      await tester.enterText(_field(S.releaseNotes), 'بهبود سرعت\nرفع اشکال');
      await tester.ensureVisible(find.byKey(const ValueKey('release-submit')));
      await tester.tap(find.byKey(const ValueKey('release-submit')));
      await _frames(tester);

      final post = adapter
          .to('/admin/app-releases')
          .where((r) => r.method == 'POST')
          .single;
      expect(post.data, {
        'platform': 'android',
        'version_name': '1.4.0',
        'build_number': 14,
        'is_mandatory': false,
        'release_notes': 'بهبود سرعت\nرفع اشکال',
        'download_url': 'https://dl.example.com/killzone-1.4.0.apk',
        'file_size': apk.length,
        'sha256': sha256.convert(apk).toString(),
        'published': true,
      });
    });

    testWidgets('blocks an APK of another app and a build not newer than '
        'the latest', (tester) async {
      final other = await ApkInspector.inspect(
        'other.apk',
        Stream.value(fakeApk(package: 'com.example.other')),
      );
      final adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        if (o.path.endsWith('/admin/app-releases')) {
          return FakeResponse.ok(_list([_releaseJson(build: 13)]));
        }
        return FakeResponse.ok(null);
      });
      await _openReleases(tester, adapter: adapter, picker: _FakePicker(other));

      await tester.tap(find.bySemanticsLabel(S.releaseCreate).first);
      await _frames(tester);
      await tester.tap(find.byKey(const ValueKey('release-pick-apk')));
      await _frames(tester);
      expect(find.textContaining('com.example.other'), findsOneWidget);
      expect(find.text(S.releaseApkRead), findsNothing);

      await tester.enterText(_field(S.releaseVersionName), '1.3.1');
      await tester.enterText(_field(S.releaseBuildNumber), '13');
      await tester.enterText(
        _field(S.releaseDownloadUrl),
        'http://dl.example.com/a.apk',
      );
      await tester.enterText(_field(S.releaseNotes), 'تغییرات');
      await tester.ensureVisible(find.byKey(const ValueKey('release-submit')));
      await tester.tap(find.byKey(const ValueKey('release-submit')));
      await _frames(tester);

      expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
      expect(find.text(S.vHttpsUrl), findsOneWidget);
      expect(find.textContaining('بزرگ‌تر از آخرین نسخه'), findsOneWidget);
    });

    testWidgets('editing sends only changed fields and confirms a mandatory '
        'switch', (tester) async {
      final adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        if (o.path.endsWith('/admin/app-releases')) {
          return FakeResponse.ok(_list([_releaseJson(id: 'rel-9', build: 13)]));
        }
        if (o.path.endsWith('/admin/app-releases/rel-9')) {
          return FakeResponse.ok(
            _releaseJson(id: 'rel-9', build: 13, mandatory: true),
            message: 'نسخهٔ برنامه به‌روزرسانی شد.',
          );
        }
        return FakeResponse.ok(null);
      });
      await _openReleases(tester, adapter: adapter);

      await tester.tap(find.textContaining('1.3.0'));
      await _frames(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('release-mandatory')),
      );
      await _frames(tester, 3);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('release-mandatory')),
          matching: find.byType(CupertinoSwitch),
        ),
      );
      await _frames(tester, 3);
      await tester.ensureVisible(find.byKey(const ValueKey('release-submit')));
      await tester.tap(find.byKey(const ValueKey('release-submit')));
      await _frames(tester);
      expect(find.text(S.releaseMandatoryConfirmTitle), findsOneWidget);
      await tester.tap(find.text(S.releaseSubmit).last);
      await _frames(tester);

      final patch = adapter.to('/admin/app-releases/rel-9').single;
      expect(patch.method, 'PATCH');
      expect(patch.data, {'is_mandatory': true});
    });

    testWidgets('archive calls DELETE after confirmation', (tester) async {
      final adapter = FakeAdapter((o) async {
        if (o.path.endsWith('/admin/me')) return FakeResponse.ok(staffJson());
        if (o.path.endsWith('/admin/app-releases')) {
          return FakeResponse.ok(_list([_releaseJson(id: 'rel-5')]));
        }
        return FakeResponse.ok(null, message: 'نسخهٔ برنامه بایگانی شد.');
      });
      await _openReleases(tester, adapter: adapter);

      await tester.tap(find.textContaining('1.3.0'));
      await _frames(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('release-archive')));
      await tester.tap(find.byKey(const ValueKey('release-archive')));
      await _frames(tester);
      await tester.tap(find.text(S.releaseArchive).last);
      await _frames(tester);

      final del = adapter.to('/admin/app-releases/rel-5').single;
      expect(del.method, 'DELETE');
    });
  });
}
