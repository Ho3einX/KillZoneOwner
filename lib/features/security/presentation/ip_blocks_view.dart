import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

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
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../data/security_repository.dart';

final _ipv4 = RegExp(
  r'^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$',
);
final _ipv6 = RegExp(r'^[0-9a-fA-F:.]{2,45}$');

bool looksLikeIp(String v) =>
    _ipv4.hasMatch(v) || (v.contains(':') && _ipv6.hasMatch(v));

/// IP blocklist — `GET /owner/ip-blocks` (filters + pagination), block via
/// `POST`, unblock via `DELETE /owner/ip-blocks/{id}`.
class IpBlocksView extends ConsumerStatefulWidget {
  const IpBlocksView({super.key});

  @override
  ConsumerState<IpBlocksView> createState() => _IpBlocksViewState();
}

class _IpBlocksViewState extends ConsumerState<IpBlocksView> {
  bool? _active = true;
  String? _ip;
  int _page = 1;
  final _search = TextEditingController();

  IpBlocksQuery get _query => (active: _active, ip: _ip, page: _page);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _unblock(IpBlock b) async {
    final text = await showTextPromptDialog(
      context,
      title: S.ipUnblock,
      body: S.ipUnblockBody,
      placeholder: S.ipUnblockReason,
      confirmLabel: S.ipUnblock,
    );
    if (text == null) return;
    try {
      final res = await ref
          .read(securityRepositoryProvider)
          .unblockIp(b.id, reason: text.isEmpty ? null : text);
      ref.invalidate(ipBlocksProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    }
  }

  void _applySearch(String v) => setState(() {
    final t = v.trim();
    _ip = t.isEmpty ? null : t;
    _page = 1;
  });

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(ipBlocksProvider(_query));
    return PageRefresher(
      onRefresh: () => ref.refresh(ipBlocksProvider(_query).future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSearchField(
            controller: _search,
            placeholder: S.ipSearchHint,
            onSubmitted: _applySearch,
            onChanged: (v) {
              if (v.isEmpty && _ip != null) _applySearch('');
            },
          ),
          const Gap(12),
          FilterChips<bool?>(
            value: _active,
            options: const {
              true: S.ipFilterActive,
              false: S.ipFilterInactive,
              null: S.all,
            },
            onChanged: (v) => setState(() {
              _active = v;
              _page = 1;
            }),
          ),
          const Gap(14),
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(ipBlocksProvider(_query)),
            data: (page) {
              if (page.items.isEmpty) {
                return EmptyView(
                  icon: AppIcons.shieldCheck,
                  title: (_ip == null && _active == true)
                      ? S.ipBlocksEmpty
                      : S.emptyFiltered,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ResponsiveGrid(
                    minTileWidth: 340,
                    minColumns: 1,
                    maxColumns: 2,
                    children: [
                      for (final b in page.items)
                        _IpBlockCard(block: b, onUnblock: () => _unblock(b)),
                    ],
                  ),
                  const Gap(6),
                  PagerBar(
                    pagination: page.pagination,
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

class _IpBlockCard extends StatelessWidget {
  const _IpBlockCard({required this.block, required this.onUnblock});

  final IpBlock block;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final b = block;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Text(label, style: AppText.footnote),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: AppText.footnote.copyWith(color: AppColors.label),
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBadge(
                icon: AppIcons.ipBlock,
                size: 30,
                color: b.active ? AppColors.red : AppColors.gray,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  b.ip,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                  style: AppText.mono.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                b.active ? S.active : S.inactive,
                tone: b.active ? Tone.danger : Tone.neutral,
              ),
            ],
          ),
          if (b.reason != null && b.reason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(b.reason!, style: AppText.subheadline),
          ],
          const SizedBox(height: 6),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 2),
          row(S.ipSource, Labels.ipSource(b.source)),
          row(S.createdAt, PersianFormat.dateTime(b.createdAt)),
          row(
            S.ipExpiresAt,
            b.permanent ? S.ipPermanent : PersianFormat.dateTime(b.expiresAt),
          ),
          if (b.unblockedAt != null)
            row(S.ipUnblockedAt, PersianFormat.dateTime(b.unblockedAt)),
          if (b.active) ...[
            const SizedBox(height: 12),
            AppButton(
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.medium,
              prefix: const Icon(AppIcons.lockOpen),
              onPress: onUnblock,
              child: const Text(S.ipUnblock),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Block an IP" sheet — `POST /owner/ip-blocks`.
Future<void> showBlockIpSheet(BuildContext context) => showAppSheet<void>(
  context,
  title: S.ipBlockCreate,
  builder: (_) => const _BlockIpForm(),
);

class _BlockIpForm extends ConsumerStatefulWidget {
  const _BlockIpForm();

  @override
  ConsumerState<_BlockIpForm> createState() => _BlockIpFormState();
}

class _BlockIpFormState extends ConsumerState<_BlockIpForm> {
  final _ip = TextEditingController();
  final _reason = TextEditingController();
  final _hours = TextEditingController(text: '24');
  bool _permanent = true;
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  @override
  void dispose() {
    _ip.dispose();
    _reason.dispose();
    _hours.dispose();
    super.dispose();
  }

  int? get _hoursValue => PersianFormat.parseInt(_hours.text);

  Future<void> _submit() async {
    final ip = PersianFormat.toLatinDigits(_ip.text.trim());
    final reason = _reason.text.trim();
    final hours = _hoursValue;
    final fields = <String, String>{
      if (ip.isEmpty) 'ip': S.vRequired else if (!looksLikeIp(ip)) 'ip': S.vIp,
      if (reason.runes.length < 3)
        'reason': tr(S.vMinLength, {'min': PersianFormat.digits(3)}),
      if (reason.runes.length > 500)
        'reason': tr(S.vMaxLength, {'max': PersianFormat.digits(500)}),
      if (!_permanent && (hours == null || hours < 1))
        'expires_at': tr(S.vMin, {'min': PersianFormat.digits(1)}),
    };
    if (fields.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: fields));
      return;
    }
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    try {
      final res = await ref
          .read(securityRepositoryProvider)
          .blockIp(
            ip: ip,
            reason: reason,
            expiresAt: _permanent
                ? null
                : DateTime.now().toUtc().add(Duration(hours: hours!)),
          );
      ref.invalidate(ipBlocksProvider);
      if (!mounted) return;
      Toasts.success(context, res.message);
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'ip', 'reason', 'expires_at'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hours = _hoursValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const InfoBanner(S.ipSelfNote),
        if (_errors.general != null) ErrorBanner(_errors.general!),
        AppTextField(
          controller: _ip,
          label: S.ipAddress,
          hint: '198.51.100.50',
          ltr: true,
          autofocus: true,
          error: _errors['ip'],
        ),
        const Gap(14),
        AppTextField(
          controller: _reason,
          label: S.ipReason,
          hint: S.ipReasonHint,
          maxLines: 3,
          minLines: 2,
          error: _errors['reason'],
        ),
        const Gap(14),
        AppSection(
          margin: EdgeInsets.zero,
          children: [
            SwitchTile(
              label: const Text(S.ipPermanentToggle),
              value: _permanent,
              onChange: (v) => setState(() => _permanent = v),
            ),
          ],
        ),
        if (!_permanent) ...[
          const Gap(14),
          AppTextField(
            controller: _hours,
            label: S.ipDurationHours,
            keyboardType: TextInputType.number,
            ltr: true,
            error: _errors['expires_at'],
            description: hours == null || hours < 1
                ? null
                : '${S.ipExpiresAt}: ${PersianFormat.dateTime(DateTime.now().toUtc().add(Duration(hours: hours)))}',
            onChange: (_) => setState(() {}),
          ),
        ],
        const Gap(20),
        LoadingButton(
          label: S.ipBlockCreate,
          icon: AppIcons.ipBlock,
          variant: AppButtonVariant.destructive,
          loading: _busy,
          onPress: _submit,
        ),
      ],
    );
  }
}
