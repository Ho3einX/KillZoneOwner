import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/competition_repository.dart';

/// Rank tier editor — `PUT /owner/rank-tiers` (replace all). Current tiers are
/// pre-filled from `GET /rankings/tiers`.
class RankTiersScreen extends ConsumerWidget {
  const RankTiersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(rankTiersProvider);
    Widget body;
    if (value.hasValue && !value.hasError) {
      body = _TiersEditor(
        key: ValueKey(value.requireValue.map((t) => t.id).join(',')),
        initial: value.requireValue,
      );
    } else if (value.hasError) {
      // The read endpoint can be unavailable (e.g. rankings module switched
      // off). The Owner can still define a fresh configuration.
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorView(
            error: value.error!,
            onRetry: () => ref.invalidate(rankTiersProvider),
          ),
          const InfoBanner(S.tiersLoadFailed),
          const _TiersEditor(initial: []),
        ],
      );
    } else {
      body = const LoadingView();
    }
    return AppPage(title: S.tiersTitle, nested: true, child: body);
  }
}

class _TierDraft {
  _TierDraft({String name = '', int? max, int? size, this.icon})
    : name = TextEditingController(text: name),
      max = TextEditingController(text: max?.toString() ?? ''),
      size = TextEditingController(text: size?.toString() ?? '');

  final TextEditingController name;
  final TextEditingController max;
  final TextEditingController size;
  final Object? icon;

  int? get maxValue => PersianFormat.parseInt(max.text);
  int? get sizeValue => PersianFormat.parseInt(size.text);

  void dispose() {
    name.dispose();
    max.dispose();
    size.dispose();
  }
}

class _TiersEditor extends ConsumerStatefulWidget {
  const _TiersEditor({super.key, required this.initial});

  final List<RankTier> initial;

  @override
  ConsumerState<_TiersEditor> createState() => _TiersEditorState();
}

class _TiersEditorState extends ConsumerState<_TiersEditor> {
  late final List<_TierDraft> _tiers;
  final Map<String, String> _errors = {};
  String? _general;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final sorted = [...widget.initial]
      ..sort((a, b) => a.minScore.compareTo(b.minScore));
    _tiers = [
      for (final t in sorted)
        _TierDraft(
          name: t.name,
          max: t.maxScore,
          size: t.leaderboardSize,
          icon: t.iconFileId,
        ),
    ];
  }

  @override
  void dispose() {
    for (final t in _tiers) {
      t.dispose();
    }
    super.dispose();
  }

  /// Minimum score of tier [i]: 0 for the first, previous max otherwise.
  int? _minOf(int i) => i == 0 ? 0 : _tiers[i - 1].maxValue;

  bool _validate() {
    _errors.clear();
    _general = null;
    if (_tiers.isEmpty) {
      _general = S.tiersEmpty;
      return false;
    }
    final names = <String>{};
    for (var i = 0; i < _tiers.length; i++) {
      final t = _tiers[i];
      final last = i == _tiers.length - 1;
      final name = t.name.text.trim();
      if (name.isEmpty) {
        _errors['$i.name'] = S.vRequired;
      } else if (name.runes.length > 64) {
        _errors['$i.name'] = tr(S.vMaxLength, {
          'max': PersianFormat.digits(64),
        });
      } else if (!names.add(name)) {
        _errors['$i.name'] = S.tierDuplicateName;
      }
      final min = _minOf(i);
      final maxText = t.max.text.trim();
      final max = t.maxValue;
      if (maxText.isEmpty) {
        if (!last) _errors['$i.max'] = S.tierOnlyLastUnbounded;
      } else if (max == null || max < 0) {
        _errors['$i.max'] = S.vInteger;
      } else if (min != null && max <= min) {
        _errors['$i.max'] = S.tierMaxGreater;
      }
      final sizeText = t.size.text.trim();
      final size = t.sizeValue;
      if (sizeText.isNotEmpty && (size == null || size < 1 || size > 500)) {
        _errors['$i.size'] = tr(S.vRange, {
          'min': PersianFormat.digits(1),
          'max': PersianFormat.digits(500),
        });
      }
    }
    return _errors.isEmpty;
  }

  Future<void> _save() async {
    if (!_validate()) {
      setState(() {});
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: S.tiersSaveConfirmTitle,
      body: S.tiersSaveConfirmBody,
      confirmLabel: S.save,
    );
    if (!ok) return;
    final payload = [
      for (var i = 0; i < _tiers.length; i++)
        RankTier(
          name: _tiers[i].name.text.trim(),
          minScore: _minOf(i)!,
          maxScore: _tiers[i].max.text.trim().isEmpty
              ? null
              : _tiers[i].maxValue,
          leaderboardSize: _tiers[i].size.text.trim().isEmpty
              ? null
              : _tiers[i].sizeValue,
          iconFileId: _tiers[i].icon,
        ),
    ];
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(competitionRepositoryProvider)
          .replaceTiers(payload);
      ref.invalidate(rankTiersProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      setState(() {
        _general = {
          e.message,
          for (final m in e.fieldErrors.values) ...m,
        }.join('\n');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _add() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_tiers.isNotEmpty && _tiers.last.max.text.trim().isEmpty) {
        // The previous last tier can no longer be unbounded.
        final min = _minOf(_tiers.length - 1) ?? 0;
        _tiers.last.max.text = '${min + 100}';
      }
      _tiers.add(_TierDraft(size: 30));
    });
  }

  void _remove(int i) {
    HapticFeedback.selectionClick();
    setState(() => _tiers.removeAt(i).dispose());
  }

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(S.tiersBody),
        if (_general != null) ErrorBanner(_general!),
        if (_tiers.isEmpty)
          const EmptyView(icon: FLucideIcons.trophy, title: S.tiersEmpty),
        for (var i = 0; i < _tiers.length; i++) ...[
          FCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.blueSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        PersianFormat.digits(i + 1),
                        style: t.typography.body.sm.copyWith(
                          color: AppColors.blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr(S.tierNumber, {'n': PersianFormat.digits(i + 1)}),
                        style: t.typography.body.sm.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    FButton.icon(
                      variant: FButtonVariant.ghost,
                      semanticsLabel: S.tierRemove,
                      onPress: _busy ? null : () => _remove(i),
                      child: const Icon(
                        FLucideIcons.trash2,
                        color: AppColors.red,
                      ),
                    ),
                  ],
                ),
                const Gap(10),
                AppTextField(
                  controller: _tiers[i].name,
                  label: S.tierName,
                  error: _errors['$i.name'],
                ),
                const Gap(10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _ReadOnlyValue(
                        label: S.tierMin,
                        value: _minOf(i) == null
                            ? '—'
                            : PersianFormat.number(_minOf(i)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppTextField(
                        controller: _tiers[i].max,
                        label: S.tierMax,
                        hint: S.tierMaxHint,
                        keyboardType: TextInputType.number,
                        ltr: true,
                        error: _errors['$i.max'],
                        onChange: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const Gap(10),
                AppTextField(
                  controller: _tiers[i].size,
                  label: S.tierLeaderboard,
                  hint: S.tierLeaderboardHint,
                  keyboardType: TextInputType.number,
                  ltr: true,
                  error: _errors['$i.size'],
                ),
              ],
            ),
          ),
          const Gap(12),
        ],
        FButton(
          variant: FButtonVariant.outline,
          prefix: const Icon(FLucideIcons.plus),
          onPress: _busy || _tiers.length >= 50 ? null : _add,
          child: const Text(S.tierAdd),
        ),
        const Gap(12),
        LoadingButton(label: S.saveChanges, loading: _busy, onPress: _save),
      ],
    );
  }
}

class _ReadOnlyValue extends StatelessWidget {
  const _ReadOnlyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: t.typography.body.sm.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: t.colors.secondary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(value, style: t.typography.body.sm),
        ),
      ],
    );
  }
}
