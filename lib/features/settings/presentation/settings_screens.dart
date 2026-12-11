import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/settings_repository.dart';
import '../domain/settings_schema.dart';
import 'field_editors.dart';
import 'tools_screen.dart';

/// Settings hub — `GET /owner/settings` (all groups), plus links to the
/// modules screen and the SMTP / push connection tests.
class SettingsHomeScreen extends ConsumerWidget {
  const SettingsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(allSettingsProvider);
    return AppPage(
      title: S.settingsTitle,
      onRefresh: () => ref.refresh(allSettingsProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSection(
            children: [
              navTile(
                context,
                title: S.modulesTitle,
                subtitle: S.settingsModulesShortcut,
                icon: AppIcons.moduleOff,
                iconColor: AppColors.green,
                onPress: () => context.push(Routes.modules),
              ),
              navTile(
                context,
                title: S.toolsTitle,
                subtitle: '${S.smtpTest} · ${S.pushTest}',
                icon: AppIcons.send,
                iconColor: AppColors.orange,
                onPress: () => context.push(Routes.tools),
              ),
            ],
          ),
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(allSettingsProvider),
            data: (groups) => AppSection(
              label: const Text(S.settingsGroups),
              children: [
                for (final g in groups.where((g) => g.group != 'modules'))
                  _groupTile(context, g),
              ],
            ),
          ),
        ],
      ),
    );
  }

  AppTile _groupTile(BuildContext context, SettingsGroup g) {
    final spec = groupSpec(g.group);
    return navTile(
      context,
      title: spec.title,
      subtitle: tr(S.settingsKeysCount, {
        'count': PersianFormat.number(g.values.length),
      }),
      icon: spec.icon,
      iconColor: spec.color,
      details: g.sensitive
          ? const StatusPill(S.settingsSensitive, tone: Tone.warning)
          : null,
      onPress: () => context.push(Routes.settingsGroup(g.group)),
    );
  }
}

/// One settings group — `GET` / `PUT /owner/settings/{group}`.
class SettingsGroupScreen extends ConsumerWidget {
  const SettingsGroupScreen({super.key, required this.group});

  final String group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(settingsGroupProvider(group));
    final spec = groupSpec(group);
    return AppPage(
      title: spec.title,
      nested: true,
      maxWidth: Insets.maxFormWidth + 80,
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(settingsGroupProvider(group)),
        data: (g) => _GroupEditor(
          key: ValueKey(jsonEncode(g.values)),
          spec: spec,
          data: g,
        ),
      ),
    );
  }
}

class _GroupEditor extends ConsumerStatefulWidget {
  const _GroupEditor({super.key, required this.spec, required this.data});

  final GroupSpec spec;
  final SettingsGroup data;

  @override
  ConsumerState<_GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends ConsumerState<_GroupEditor> {
  late Map<String, Object?> _draft;
  Map<String, String> _fieldErrors = {};
  String? _general;
  bool _busy = false;
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _draft = _deepCopy(widget.data.values);
  }

  static Map<String, Object?> _deepCopy(Map<String, dynamic> m) =>
      Map<String, Object?>.from(jsonDecode(jsonEncode(m)) as Map);

  List<String> get _orderedKeys {
    final keys = <String>[
      for (final f in widget.spec.fields)
        if (widget.data.values.containsKey(f.key)) f.key,
    ];
    for (final k in widget.data.values.keys) {
      if (!keys.contains(k)) keys.add(k);
    }
    return keys;
  }

  static bool _same(Object? a, Object? b) {
    if (a is RawInput || b is RawInput) return a == b;
    try {
      return jsonEncode(a) == jsonEncode(b);
    } catch (_) {
      return false;
    }
  }

  Map<String, Object?> get _changes => {
    for (final k in _draft.keys)
      if (!_same(_draft[k], widget.data.values[k])) k: _draft[k],
  };

  Future<void> _save() async {
    final changes = _changes;
    if (changes.isEmpty) {
      Toasts.success(context, S.settingsNoChanges);
      return;
    }
    final errors = <String, String>{};
    final payload = <String, Object?>{};
    changes.forEach((k, v) {
      final spec = fieldSpec(widget.spec, k, widget.data.values[k]);
      final e = validateSetting(spec, v);
      if (e != null) {
        errors[k] = e;
      } else {
        payload[k] = toApiValue(spec, v);
      }
    });
    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors = errors;
        _general = null;
      });
      return;
    }
    String? password;
    if (widget.data.sensitive) {
      password = await showPasswordConfirmDialog(context);
      if (password == null) return;
    }
    await _submit(payload, password);
  }

  Future<void> _submit(Map<String, Object?> payload, String? password) async {
    setState(() {
      _busy = true;
      _fieldErrors = {};
      _general = null;
    });
    try {
      final res = await ref
          .read(settingsRepositoryProvider)
          .update(
            widget.spec.key,
            payload,
            confirmPassword: password,
            sensitive: widget.data.sensitive,
          );
      ref.invalidate(settingsGroupProvider(widget.spec.key));
      ref.invalidate(allSettingsProvider);
      if (widget.spec.key == 'modules') ref.invalidate(modulesProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'confirmation_required') {
        setState(() => _busy = false);
        final retry = await showPasswordConfirmDialog(
          context,
          error: e.fieldError('confirm_password') ?? e.message,
        );
        if (retry != null) await _submit(payload, retry);
        return;
      }
      final fields = <String, String>{};
      final extra = <String>[];
      e.fieldErrors.forEach((k, msgs) {
        if (msgs.isEmpty) return;
        final root = k.split('.').first;
        if (_draft.containsKey(root)) {
          fields.putIfAbsent(root, () => msgs.first);
        } else {
          extra.addAll(msgs);
        }
      });
      setState(() {
        _fieldErrors = fields;
        _general = {e.message, ...extra}.join('\n');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final dirty = _changes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (spec.description != null) InfoBanner(spec.description!),
        if (widget.data.sensitive)
          const InfoBanner(S.settingsSensitiveNote, icon: AppIcons.lock),
        if (_general != null) ErrorBanner(_general!),
        const Gap(4),
        ..._fields(spec),
        const Gap(8),
        LoadingButton(
          label: S.saveChanges,
          loading: _busy,
          onPress: dirty ? _save : null,
        ),
        if (dirty) ...[
          const Gap(8),
          AppButton(
            variant: AppButtonVariant.ghost,
            onPress: _busy
                ? null
                : () => setState(() {
                    _draft = _deepCopy(widget.data.values);
                    _epoch++;
                    _fieldErrors = {};
                    _general = null;
                  }),
            child: const Text(S.settingsDiscard),
          ),
        ],
        if (spec.key == 'smtp') ...[
          const Gap(Insets.section),
          const SmtpTestCard(),
        ],
        if (spec.key == 'firebase') ...[
          const Gap(Insets.section),
          const PushTestCard(),
        ],
      ],
    );
  }

  /// Field editors in schema order; consecutive on/off settings share one
  /// grouped section, like a Settings.app page.
  List<Widget> _fields(GroupSpec spec) {
    final out = <Widget>[];
    final switches = <Widget>[];
    void flush() {
      if (switches.isEmpty) return;
      out.add(AppSection(children: [...switches]));
      switches.clear();
    }

    for (final key in _orderedKeys) {
      final field = fieldSpec(spec, key, widget.data.values[key]);
      final editor = SettingFieldEditor(
        key: ValueKey('${spec.key}.$key.$_epoch'),
        spec: field,
        value: _draft[key],
        error: _fieldErrors[key],
        onChanged: (v) => setState(() {
          _draft[key] = v;
          _fieldErrors.remove(key);
        }),
      );
      if (field.kind == FieldKind.boolean) {
        switches.add(editor);
      } else {
        flush();
        out.add(
          Padding(padding: const EdgeInsets.only(bottom: 20), child: editor),
        );
      }
    }
    flush();
    return out;
  }
}
