import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/competition_repository.dart';

/// Season management — `GET` / `PUT /owner/seasons/config` and
/// `POST /owner/seasons/rollover` (with an `Idempotency-Key`).
class SeasonsScreen extends ConsumerWidget {
  const SeasonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(seasonConfigProvider);
    return AppPage(
      title: S.seasonsTitle,
      nested: true,
      maxWidth: 980,
      onRefresh: () => ref.refresh(seasonConfigProvider.future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(seasonConfigProvider),
        data: (c) => _SeasonBody(
          key: ValueKey('${c.id}-${c.lengthDays}-${c.autoRollover}'),
          config: c,
        ),
      ),
    );
  }
}

class _SeasonBody extends ConsumerStatefulWidget {
  const _SeasonBody({super.key, required this.config});

  final SeasonConfig config;

  @override
  ConsumerState<_SeasonBody> createState() => _SeasonBodyState();
}

class _SeasonBodyState extends ConsumerState<_SeasonBody> {
  late final _length = TextEditingController(
    text: '${widget.config.lengthDays}',
  );
  late bool _auto = widget.config.autoRollover;
  bool _applyCurrent = false;
  bool _saving = false;
  bool _rolling = false;
  FormErrors _errors = FormErrors.empty;

  /// One key per rollover intent, reused if the user retries after a
  /// network failure so the server can de-duplicate.
  String? _rolloverKey;

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  Future<void> _saveConfig() async {
    final days = PersianFormat.parseInt(_length.text);
    if (days == null || days < 1 || days > 365) {
      setState(
        () => _errors = FormErrors(
          fields: {
            'length_days': tr(S.vRange, {
              'min': PersianFormat.digits(1),
              'max': PersianFormat.digits(365),
            }),
          },
        ),
      );
      return;
    }
    setState(() {
      _saving = true;
      _errors = FormErrors.empty;
    });
    try {
      final res = await ref
          .read(competitionRepositoryProvider)
          .updateSeasonConfig(
            lengthDays: days,
            autoRollover: _auto,
            applyToCurrent: _applyCurrent ? true : null,
          );
      ref.invalidate(seasonConfigProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {
            'length_days',
            'auto_rollover',
            'apply_to_current',
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _rollover() async {
    final ok = await showConfirmDialog(
      context,
      title: S.seasonRollover,
      body: '${S.seasonRolloverBody}\n\n${S.seasonRolloverConfirmCheck}',
      confirmLabel: S.seasonRollover,
      destructive: true,
    );
    if (!ok) return;
    _rolloverKey ??= ApiClient.newIdempotencyKey();
    setState(() => _rolling = true);
    try {
      final res = await ref
          .read(competitionRepositoryProvider)
          .rollover(seasonId: widget.config.id, idempotencyKey: _rolloverKey!);
      _rolloverKey = null;
      ref.invalidate(seasonConfigProvider);
      if (!mounted) return;
      final r = res.data;
      Toasts.success(
        context,
        '${res.message}\n${tr(S.seasonRolloverResult, {'from': PersianFormat.digits(r.fromSeason), 'to': PersianFormat.digits(r.toSeason), 'users': PersianFormat.number(r.usersAffected)})}',
      );
    } on ApiException catch (e) {
      // Keep the key only when the outcome is unknown (network/timeout/5xx).
      if (!e.isRetryable) _rolloverKey = null;
      if (mounted) Toasts.error(context, e);
    } finally {
      if (mounted) setState(() => _rolling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.config;
    final total = c.startsAt != null && c.endsAt != null
        ? c.endsAt!.difference(c.startsAt!).inSeconds
        : 0;
    final progress = total <= 0
        ? 0.0
        : (1 - c.secondsRemaining / total).clamp(0.0, 1.0);
    final hero = Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Insets.cardRadius + 4),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF3B2A63), Color(0xFF21183A), AppColors.cell],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(AppIcons.trophy, color: AppColors.yellow, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  PersianFormat.digits(c.name),
                  style: AppText.title2,
                ),
              ),
              StatusPill(
                Labels.seasonStatus(c.status),
                tone: c.status == 'active' ? Tone.success : Tone.neutral,
              ),
            ],
          ),
          const Gap(18),
          ProgressBar(value: progress, color: AppColors.purple, height: 8),
          const Gap(10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${S.seasonRemaining}: ${PersianFormat.duration(c.secondsRemaining)}',
                  style: AppText.footnote.copyWith(color: AppColors.label),
                ),
              ),
              Text(
                '٪${PersianFormat.number((progress * 100).round())}',
                style: AppText.footnote.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );

    final info = [
      hero,
      const Gap(Insets.section),
      AppSection(
        label: const Text(S.seasonCurrent),
        children: [
          infoTile(
            context,
            label: S.seasonNumber,
            value: PersianFormat.number(c.number),
          ),
          infoTile(
            context,
            label: S.seasonStarts,
            value: PersianFormat.dateTime(c.startsAt),
          ),
          infoTile(
            context,
            label: S.seasonEnds,
            value: PersianFormat.dateTime(c.endsAt),
          ),
          if (c.archivedAt != null)
            infoTile(
              context,
              label: S.seasonArchivedAt,
              value: PersianFormat.dateTime(c.archivedAt),
            ),
          infoTile(context, label: S.seasonRule, value: S.seasonRuleValue),
        ],
      ),
    ];

    final config = [
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, bottom: 7),
        child: Text(
          S.seasonConfig,
          style: AppText.footnote.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      if (_errors.general != null) ErrorBanner(_errors.general!),
      AppTextField(
        controller: _length,
        label: S.seasonLength,
        hint: S.seasonLengthHint,
        keyboardType: TextInputType.number,
        ltr: true,
        error: _errors['length_days'],
      ),
      const Gap(16),
      AppSection(
        margin: const EdgeInsets.only(bottom: 16),
        children: [
          SwitchTile(
            label: const Text(S.seasonAutoRollover),
            description: const Text(S.seasonAutoRolloverDesc),
            value: _auto,
            onChange: (v) => setState(() => _auto = v),
          ),
          SwitchTile(
            label: const Text(S.seasonApplyCurrent),
            description: const Text(S.seasonApplyCurrentDesc),
            value: _applyCurrent,
            onChange: (v) => setState(() => _applyCurrent = v),
          ),
        ],
      ),
      LoadingButton(
        label: S.saveChanges,
        loading: _saving,
        onPress: _saveConfig,
      ),
      const Gap(Insets.section + 8),
      const AppBanner(
        tone: Tone.danger,
        title: Text(S.seasonRollover),
        subtitle: Text(S.seasonRolloverBody),
      ),
      const Gap(12),
      LoadingButton(
        label: S.seasonRollover,
        icon: AppIcons.rollover,
        variant: AppButtonVariant.destructiveSoft,
        loading: _rolling,
        onPress: c.status == 'active' ? _rollover : null,
      ),
    ];

    return TwoColumn(breakpoint: 820, start: info, end: config);
  }
}
