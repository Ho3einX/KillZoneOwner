import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/settings_repository.dart';

/// Module switches — `GET /owner/modules` / `PUT /owner/modules`
/// (always requires `confirm_password`).
class ModulesScreen extends ConsumerWidget {
  const ModulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(modulesProvider);
    return AppPage(
      title: S.modulesTitle,
      nested: true,
      onRefresh: () => ref.refresh(modulesProvider.future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(modulesProvider),
        data: (g) => _ModulesForm(
          key: ValueKey(g.values.toString()),
          values: {for (final e in g.values.entries) e.key: e.value == true},
        ),
      ),
    );
  }
}

class _ModulesForm extends ConsumerStatefulWidget {
  const _ModulesForm({super.key, required this.values});

  final Map<String, bool> values;

  @override
  ConsumerState<_ModulesForm> createState() => _ModulesFormState();
}

class _ModulesFormState extends ConsumerState<_ModulesForm> {
  late Map<String, bool> _draft = {...widget.values};
  bool _busy = false;
  String? _error;

  Map<String, bool> get _changes => {
    for (final e in _draft.entries)
      if (widget.values[e.key] != e.value) e.key: e.value,
  };

  Future<void> _save({String? passwordError}) async {
    final changes = _changes;
    if (changes.isEmpty) return;
    final password = await showPasswordConfirmDialog(
      context,
      error: passwordError,
    );
    if (password == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(settingsRepositoryProvider)
          .updateModules(changes, password);
      ref.invalidate(modulesProvider);
      ref.invalidate(allSettingsProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (e.code == 'confirmation_required' ||
          e.fieldError('confirm_password') != null) {
        await _save(
          passwordError: e.fieldError('confirm_password') ?? e.message,
        );
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final changes = _changes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(S.modulesBody),
        if (_error != null) ErrorBanner(_error!),
        FTileGroup(
          children: [
            for (final key in _draft.keys)
              FTile(
                title: Text(Labels.module(key)),
                subtitle: Text(
                  key,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                ),
                suffix: FSwitch(
                  value: _draft[key]!,
                  onChange: _busy
                      ? null
                      : (v) {
                          HapticFeedback.selectionClick();
                          setState(() => _draft[key] = v);
                        },
                ),
              ),
          ],
        ),
        const Gap(20),
        if (changes > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Center(
              child: Text(
                tr(S.modulesUnsaved, {'count': PersianFormat.number(changes)}),
                style: context.theme.typography.body.xs.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ),
          ),
        LoadingButton(
          label: S.saveChanges,
          loading: _busy,
          onPress: changes > 0 ? _save : null,
        ),
        if (changes > 0) ...[
          const Gap(8),
          FButton(
            variant: FButtonVariant.ghost,
            onPress: _busy
                ? null
                : () => setState(() => _draft = {...widget.values}),
            child: const Text(S.settingsDiscard),
          ),
        ],
      ],
    );
  }
}
