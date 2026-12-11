import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../data/apk_picker.dart';
import '../data/app_release_repository.dart';
import '../domain/apk_inspector.dart';

final _versionNameRe = RegExp(r'^[0-9A-Za-z.\-+]+$');
final _sha256Re = RegExp(r'^[0-9a-fA-F]{64}$');
const _maxInt = 2100000000;

/// Human-readable size, e.g. `۴۸٫۲ مگابایت`.
String formatBytes(int bytes) {
  if (bytes < 1024 * 1024) {
    return '${PersianFormat.number((bytes / 1024).ceil())} کیلوبایت';
  }
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
  return '${PersianFormat.digits(mb.replaceAll('.', '٫'))} مگابایت';
}

/// Releases of the player app offered by its in-app updater —
/// `GET` / `POST /admin/app-releases`, `PATCH` / `DELETE /{id}`.
class AppReleasesScreen extends ConsumerStatefulWidget {
  const AppReleasesScreen({super.key});

  @override
  ConsumerState<AppReleasesScreen> createState() => _AppReleasesScreenState();
}

class _AppReleasesScreenState extends ConsumerState<AppReleasesScreen> {
  String? _platform;
  int _page = 1;

  AppReleasesQuery get _query => (platform: _platform, page: _page);

  /// Newest build per platform among the loaded releases (page 1 is newest).
  Map<String, int> _latest(
    List<AppRelease> items, {
    bool publishedOnly = false,
  }) {
    final out = <String, int>{};
    for (final r in items) {
      if (publishedOnly && !r.published) continue;
      if (r.buildNumber > (out[r.platform] ?? 0)) {
        out[r.platform] = r.buildNumber;
      }
    }
    return out;
  }

  void _open(AppRelease? release, Map<String, int> latest) {
    HapticFeedback.selectionClick();
    showAppSheet<void>(
      context,
      title: release == null ? S.releaseCreate : S.releaseEdit,
      builder: (_) => ReleaseForm(release: release, latestBuilds: latest),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(appReleasesProvider(_query));
    final loaded = value.hasValue ? value.requireValue.items : <AppRelease>[];
    final latest = _page == 1 ? _latest(loaded) : const <String, int>{};
    final live = _page == 1
        ? _latest(loaded, publishedOnly: true)
        : const <String, int>{};
    return AppPage(
      title: S.releasesTitle,
      nested: true,
      actions: [
        FHeaderAction(
          icon: const Icon(FLucideIcons.plus),
          semanticsLabel: S.releaseCreate,
          onPress: () => _open(null, latest),
        ),
      ],
      onRefresh: () => ref.refresh(appReleasesProvider(_query).future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InfoBanner(S.releasesIntro, icon: FLucideIcons.download),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (v, label) in [
                  (null, S.all),
                  ('android', Labels.platform('android')),
                  ('ios', Labels.platform('ios')),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FButton(
                      size: FButtonSizeVariant.sm,
                      mainAxisSize: MainAxisSize.min,
                      variant: _platform == v
                          ? FButtonVariant.primary
                          : FButtonVariant.outline,
                      onPress: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _platform = v;
                          _page = 1;
                        });
                      },
                      child: Text(label),
                    ),
                  ),
              ],
            ),
          ),
          const Gap(12),
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(appReleasesProvider(_query)),
            data: (paged) {
              if (paged.items.isEmpty) {
                return EmptyView(
                  icon: FLucideIcons.packageOpen,
                  title: S.releasesEmpty,
                  action: FButton(
                    mainAxisSize: MainAxisSize.min,
                    prefix: const Icon(FLucideIcons.plus),
                    onPress: () => _open(null, latest),
                    child: const Text(S.releaseCreate),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FTileGroup(
                    children: [
                      for (final r in paged.items)
                        _releaseTile(
                          context,
                          r,
                          isLatest:
                              r.published && live[r.platform] == r.buildNumber,
                          onPress: () => _open(r, latest),
                        ),
                    ],
                  ),
                  PagerBar(
                    pagination: paged.pagination,
                    onPage: (p) => setState(() => _page = p),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

FTile _releaseTile(
  BuildContext context,
  AppRelease r, {
  required bool isLatest,
  required VoidCallback onPress,
}) {
  final t = context.theme;
  final firstLine = r.releaseNotes.split('\n').first.trim();
  return FTile(
    prefix: CircleAvatar(
      radius: 18,
      backgroundColor: r.isMandatory ? AppColors.redSoft : AppColors.blueSoft,
      child: Icon(
        r.platform == 'ios' ? FLucideIcons.apple : FLucideIcons.smartphone,
        size: 18,
        color: r.isMandatory ? AppColors.red : AppColors.blue,
      ),
    ),
    title: Text.rich(
      TextSpan(
        children: [
          TextSpan(text: r.versionName),
          const TextSpan(text: '  '),
          TextSpan(
            text: tr(S.releaseBuild, {
              'build': PersianFormat.digits(r.buildNumber),
            }),
            style: t.typography.body.xs.copyWith(
              color: t.colors.mutedForeground,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          [
            (r.title?.isNotEmpty ?? false) ? r.title! : firstLine,
            if (r.publishedAt != null) PersianFormat.date(r.publishedAt),
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            if (isLatest) const StatusPill(S.releaseLatest, tone: Tone.info),
            if (r.isMandatory)
              const StatusPill(S.releaseMandatory, tone: Tone.danger),
            StatusPill(
              r.published ? S.releasePublished : S.releaseDraft,
              tone: r.published ? Tone.success : Tone.neutral,
            ),
          ],
        ),
      ],
    ),
    suffix: Icon(forwardIcon(context)),
    onPress: onPress,
  );
}

/// Create (POST) or edit (PATCH) form for one release, with an optional APK
/// pick that fills `version_name`, `build_number`, `file_size` and `sha256`.
class ReleaseForm extends ConsumerStatefulWidget {
  const ReleaseForm({super.key, this.release, this.latestBuilds = const {}});

  final AppRelease? release;

  /// Newest published-or-draft build per platform, for the "must be newer"
  /// check on create.
  final Map<String, int> latestBuilds;

  @override
  ConsumerState<ReleaseForm> createState() => _ReleaseFormState();
}

class _ReleaseFormState extends ConsumerState<ReleaseForm> {
  AppRelease? get _r => widget.release;
  bool get _isNew => _r == null;

  late String _platform = _r?.platform ?? 'android';
  late final _versionName = TextEditingController(text: _r?.versionName ?? '');
  late final _build = TextEditingController(
    text: _r == null ? '' : '${_r!.buildNumber}',
  );
  late final _url = TextEditingController(text: _r?.downloadUrl ?? '');
  late final _size = TextEditingController(
    text: _r?.fileSize == null ? '' : '${_r!.fileSize}',
  );
  late final _sha = TextEditingController(text: _r?.sha256 ?? '');
  late final _title = TextEditingController(text: _r?.title ?? '');
  late final _notes = TextEditingController(text: _r?.releaseNotes ?? '');
  late final _minBuild = TextEditingController(
    text: _r?.minSupportedBuild == null ? '' : '${_r!.minSupportedBuild}',
  );
  late bool _mandatory = _r?.isMandatory ?? false;
  late bool _published = _r?.published ?? true;

  ApkInfo? _apk;
  String? _apkError;
  bool _reading = false;
  bool _busy = false;
  bool _archiving = false;
  FormErrors _errors = FormErrors.empty;

  /// Version and build come from the picked APK and are not editable then.
  bool get _lockedByApk => _apk?.hasManifest ?? false;

  @override
  void dispose() {
    for (final c in [
      _versionName,
      _build,
      _url,
      _size,
      _sha,
      _title,
      _notes,
      _minBuild,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickApk() async {
    HapticFeedback.selectionClick();
    setState(() {
      _reading = true;
      _apkError = null;
    });
    try {
      final info = await ref.read(apkPickerProvider).pick();
      if (info == null || !mounted) return;
      final pkg = info.packageName;
      if (pkg != null && pkg != AppConfig.playerAppId) {
        setState(
          () => _apkError = tr(S.releaseApkWrongPackage, {
            'found': pkg,
            'expected': AppConfig.playerAppId,
          }),
        );
        return;
      }
      if (!_isNew &&
          info.versionCode != null &&
          info.versionCode != _r!.buildNumber) {
        setState(
          () => _apkError = tr(S.releaseApkBuildMismatch, {
            'found': PersianFormat.digits(info.versionCode),
            'expected': PersianFormat.digits(_r!.buildNumber),
          }),
        );
        return;
      }
      setState(() {
        _apk = info;
        _size.text = '${info.size}';
        _sha.text = info.sha256;
        if (_isNew) _platform = 'android';
        if (info.versionCode != null && _isNew) {
          _build.text = '${info.versionCode}';
        }
        if (info.versionName != null &&
            _versionNameRe.hasMatch(info.versionName!)) {
          _versionName.text = info.versionName!;
        }
        if (!info.hasManifest) _apkError = S.releaseApkUnreadable;
      });
    } on ApkInspectException catch (e) {
      if (mounted) {
        setState(
          () => _apkError = e.reason == 'no_manifest'
              ? S.releaseApkNoManifest
              : S.releaseApkNotZip,
        );
      }
    } catch (_) {
      if (mounted) setState(() => _apkError = S.releaseApkNotZip);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  int? _optInt(TextEditingController c) =>
      c.text.trim().isEmpty ? null : PersianFormat.parseInt(c.text);

  Map<String, String> _validate() {
    final name = _versionName.text.trim();
    final build = PersianFormat.parseInt(_build.text);
    final url = _url.text.trim();
    final uri = Uri.tryParse(url);
    final size = _optInt(_size);
    final sha = _sha.text.trim();
    final notes = _notes.text.trim();
    final title = _title.text.trim();
    final min = _optInt(_minBuild);
    final latest = widget.latestBuilds[_platform];
    return {
      if (name.isEmpty) 'version_name': S.vRequired,
      if (name.isNotEmpty && !_versionNameRe.hasMatch(name))
        'version_name': S.vVersionName,
      if (name.length > 32)
        'version_name': tr(S.vMaxLength, {'max': PersianFormat.digits(32)}),
      if (_isNew && build == null) 'build_number': S.vInteger,
      if (_isNew && build != null && (build < 1 || build > _maxInt))
        'build_number': tr(S.vRange, {
          'min': PersianFormat.digits(1),
          'max': PersianFormat.number(_maxInt),
        }),
      if (_isNew &&
          _published &&
          build != null &&
          latest != null &&
          build <= latest)
        'build_number': tr(S.releaseBuildNotNewer, {
          'build': PersianFormat.digits(latest),
        }),
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          url.contains(' '))
        'download_url': S.vHttpsUrl,
      if (_size.text.trim().isNotEmpty &&
          (size == null || size < 1 || size > 2000000000))
        'file_size': tr(S.vRange, {
          'min': PersianFormat.digits(1),
          'max': PersianFormat.number(2000000000),
        }),
      if (sha.isNotEmpty && !_sha256Re.hasMatch(sha)) 'sha256': S.vSha256,
      if (title.runes.length > 150)
        'title': tr(S.vMaxLength, {'max': PersianFormat.digits(150)}),
      if (notes.runes.length < 2)
        'release_notes': tr(S.vMinLength, {'min': PersianFormat.digits(2)}),
      if (notes.runes.length > 5000)
        'release_notes': tr(S.vMaxLength, {'max': PersianFormat.number(5000)}),
      if (_minBuild.text.trim().isNotEmpty &&
          (min == null || min < 0 || min > _maxInt))
        'min_supported_build': S.vInteger,
      if (min != null && min > (_isNew ? (build ?? _maxInt) : _r!.buildNumber))
        'min_supported_build': S.releaseMinTooHigh,
    };
  }

  /// PATCH body: only fields that changed; cleared optional fields send null.
  Map<String, Object?> _changes() {
    final r = _r!;
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final out = <String, Object?>{};
    void put(String key, Object? now, Object? before) {
      if (now != before) out[key] = now;
    }

    put('version_name', _versionName.text.trim(), r.versionName);
    put('download_url', _url.text.trim(), r.downloadUrl);
    put('file_size', _optInt(_size), r.fileSize);
    put('sha256', opt(_sha)?.toLowerCase(), r.sha256?.toLowerCase());
    put('title', opt(_title), r.title);
    put('release_notes', _notes.text.trim(), r.releaseNotes);
    put('min_supported_build', _optInt(_minBuild), r.minSupportedBuild);
    put('is_mandatory', _mandatory, r.isMandatory);
    put('published', _published, r.published);
    return out;
  }

  /// Forcing everyone onto a build needs one deliberate confirmation.
  bool get _forcesUpdate {
    final min = _optInt(_minBuild);
    final forces = _mandatory || (min != null && min > 0);
    if (!_published || !forces) return false;
    if (_isNew) return true;
    final r = _r!;
    return !r.published ||
        _mandatory != r.isMandatory ||
        min != r.minSupportedBuild;
  }

  Future<void> _submit() async {
    final fields = _validate();
    if (fields.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: fields));
      return;
    }
    Map<String, Object?>? changes;
    if (!_isNew) {
      changes = _changes();
      if (changes.isEmpty) {
        setState(() => _errors = const FormErrors(general: S.releaseNoChanges));
        return;
      }
    }
    if (_forcesUpdate) {
      final ok = await showConfirmDialog(
        context,
        title: S.releaseMandatoryConfirmTitle,
        body: S.releaseMandatoryConfirmBody,
        confirmLabel: S.releaseSubmit,
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    final repo = ref.read(appReleaseRepositoryProvider);
    try {
      final String message;
      if (_isNew) {
        final title = _title.text.trim();
        final sha = _sha.text.trim();
        message = (await repo.create(
          AppReleaseDraft(
            platform: _platform,
            versionName: _versionName.text.trim(),
            buildNumber: PersianFormat.parseInt(_build.text)!,
            minSupportedBuild: _optInt(_minBuild),
            isMandatory: _mandatory,
            title: title.isEmpty ? null : title,
            releaseNotes: _notes.text.trim(),
            downloadUrl: _url.text.trim(),
            fileSize: _optInt(_size),
            sha256: sha.isEmpty ? null : sha.toLowerCase(),
            published: _published,
          ),
        )).message;
      } else {
        message = (await repo.update(_r!.id, changes!)).message;
      }
      ref.invalidate(appReleasesProvider);
      if (!mounted) return;
      Toasts.success(context, message);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {
            'version_name',
            'build_number',
            'download_url',
            'file_size',
            'sha256',
            'title',
            'release_notes',
            'min_supported_build',
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _archive() async {
    final ok = await showConfirmDialog(
      context,
      title: S.releaseArchive,
      body: S.releaseArchiveBody,
      confirmLabel: S.releaseArchive,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _archiving = true);
    try {
      final res = await ref.read(appReleaseRepositoryProvider).archive(_r!.id);
      ref.invalidate(appReleasesProvider);
      if (!mounted) return;
      Toasts.success(context, res.message);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    } finally {
      if (mounted) setState(() => _archiving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final muted = t.typography.body.xs.copyWith(
      color: t.colors.mutedForeground,
      height: 1.7,
    );
    final apk = _apk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_errors.general != null) ErrorBanner(_errors.general!),

        // ── APK ────────────────────────────────────────────────────────────
        if (_platform == 'android') ...[
          _caption(context, S.releaseApkSection),
          FCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (apk == null)
                  Text(S.releaseApkHint, style: muted)
                else ...[
                  Row(
                    children: [
                      const Icon(
                        FLucideIcons.fileCheck,
                        color: AppColors.green,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          apk.fileName,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                          style: t.typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Gap(8),
                  Text(
                    [
                      formatBytes(apk.size),
                      if (apk.versionName != null) apk.versionName!,
                      if (apk.versionCode != null)
                        tr(S.releaseBuild, {
                          'build': PersianFormat.digits(apk.versionCode),
                        }),
                    ].join(' · '),
                    style: muted,
                  ),
                  if (apk.packageName != null)
                    Text(
                      '${S.releaseApkPackage}: ${apk.packageName}',
                      style: muted,
                    ),
                  if (apk.hasManifest) ...[
                    const Gap(6),
                    Text(
                      S.releaseApkRead,
                      style: muted.copyWith(color: AppColors.green),
                    ),
                  ],
                ],
                if (_apkError != null) ...[
                  const Gap(8),
                  Text(_apkError!, style: muted.copyWith(color: AppColors.red)),
                ],
                const Gap(12),
                LoadingButton(
                  key: const ValueKey('release-pick-apk'),
                  label: _reading
                      ? S.releaseApkReading
                      : (apk == null ? S.releaseApkPick : S.releaseApkReplace),
                  icon: FLucideIcons.fileUp,
                  variant: FButtonVariant.outline,
                  loading: _reading,
                  onPress: _busy ? null : _pickApk,
                ),
              ],
            ),
          ),
        ],

        // ── Version ────────────────────────────────────────────────────────
        _caption(context, S.releaseVersionSection),
        if (_isNew) ...[
          FSelect<String>(
            items: {
              Labels.platform('android'): 'android',
              Labels.platform('ios'): 'ios',
            },
            label: const Text(S.releasePlatform),
            control: FSelectControl.lifted(
              value: _platform,
              onChange: (v) => setState(() {
                _platform = v ?? 'android';
                if (_platform != 'android') _apk = null;
              }),
            ),
          ),
          const Gap(14),
        ],
        AppTextField(
          controller: _versionName,
          label: S.releaseVersionName,
          hint: S.releaseVersionNameHint,
          description: S.releaseVersionNameDesc,
          ltr: true,
          enabled: !_lockedByApk || _apk?.versionName == null,
          error: _errors['version_name'],
        ),
        const Gap(14),
        AppTextField(
          controller: _build,
          label: S.releaseBuildNumber,
          hint: S.releaseBuildNumberHint,
          description: S.releaseBuildNumberDesc,
          keyboardType: TextInputType.number,
          ltr: true,
          enabled: _isNew && !_lockedByApk,
          error: _errors['build_number'],
        ),

        // ── Download ───────────────────────────────────────────────────────
        _caption(context, S.releaseDownloadSection),
        AppTextField(
          controller: _url,
          label: S.releaseDownloadUrl,
          hint: 'https://dl.example.com/killzone-1.4.0.apk',
          description: S.releaseDownloadUrlDesc,
          keyboardType: TextInputType.url,
          ltr: true,
          error: _errors['download_url'],
        ),
        const Gap(14),
        AppTextField(
          controller: _size,
          label: '${S.releaseFileSize} (${S.optional})',
          keyboardType: TextInputType.number,
          ltr: true,
          enabled: apk == null,
          error: _errors['file_size'],
        ),
        const Gap(14),
        AppTextField(
          controller: _sha,
          label: '${S.releaseSha256} (${S.optional})',
          description: S.releaseSha256Desc,
          ltr: true,
          enabled: apk == null,
          error: _errors['sha256'],
        ),

        // ── Notes ──────────────────────────────────────────────────────────
        _caption(context, S.releaseNotesSection),
        AppTextField(
          controller: _title,
          label: '${S.releaseTitle} (${S.optional})',
          hint: S.releaseTitleHint,
          error: _errors['title'],
        ),
        const Gap(14),
        AppTextField(
          controller: _notes,
          label: S.releaseNotes,
          hint: S.releaseNotesHint,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          maxLines: 6,
          error: _errors['release_notes'],
        ),

        // ── Rules ──────────────────────────────────────────────────────────
        _caption(context, S.releaseRulesSection),
        FCard(
          child: Column(
            children: [
              FSwitch(
                key: const ValueKey('release-mandatory'),
                label: const Text(S.releaseIsMandatory),
                description: const Text(S.releaseIsMandatoryDesc),
                value: _mandatory,
                onChange: (v) => setState(() => _mandatory = v),
              ),
              const Gap(14),
              FSwitch(
                key: const ValueKey('release-published'),
                label: const Text(S.releasePublishNow),
                description: const Text(S.releasePublishNowDesc),
                value: _published,
                onChange: (v) => setState(() => _published = v),
              ),
            ],
          ),
        ),
        const Gap(14),
        AppTextField(
          controller: _minBuild,
          label: S.releaseMinSupported,
          hint: S.releaseMinSupportedHint,
          description: S.releaseMinSupportedDesc,
          keyboardType: TextInputType.number,
          ltr: true,
          error: _errors['min_supported_build'],
        ),
        if (!_isNew && _r!.publishedAt != null) ...[
          const Gap(14),
          FTileGroup(
            children: [
              infoTile(
                context,
                label: S.releasePublishedAt,
                value: PersianFormat.dateTime(_r!.publishedAt),
              ),
            ],
          ),
        ],
        const Gap(20),
        LoadingButton(
          key: const ValueKey('release-submit'),
          label: _isNew
              ? (_published ? S.releaseSubmit : S.releaseSaveDraft)
              : S.saveChanges,
          icon: _isNew && _published ? FLucideIcons.rocket : null,
          loading: _busy,
          onPress: _reading || _archiving ? null : _submit,
        ),
        if (!_isNew) ...[
          const Gap(10),
          LoadingButton(
            key: const ValueKey('release-archive'),
            label: S.releaseArchive,
            icon: FLucideIcons.archive,
            variant: FButtonVariant.destructive,
            loading: _archiving,
            onPress: _busy ? null : _archive,
          ),
        ],
      ],
    );
  }

  Widget _caption(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: context.theme.typography.body.sm.copyWith(
        color: context.theme.colors.mutedForeground,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
