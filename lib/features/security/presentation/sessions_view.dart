import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../data/security_repository.dart';

final _uuidRe = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Sessions of any user/admin — `GET /owner/sessions`, terminate one with
/// `DELETE /owner/sessions/{id}`, all with
/// `POST /owner/sessions/revoke-account`.
///
/// The Owner API has no user search, so the account is identified by its
/// public UUID (admins can be opened from their detail screen).
class SessionsView extends ConsumerStatefulWidget {
  const SessionsView({super.key, this.accountType, this.accountId});

  final String? accountType;
  final String? accountId;

  @override
  ConsumerState<SessionsView> createState() => _SessionsViewState();
}

class _SessionsViewState extends ConsumerState<SessionsView> {
  late String _type = widget.accountType == 'admin' ? 'admin' : 'user';
  late final _id = TextEditingController(text: widget.accountId ?? '');
  String? _idError;
  bool _includeRevoked = false;
  int _page = 1;
  SessionsQuery? _query;

  @override
  void initState() {
    super.initState();
    if (widget.accountId != null && _uuidRe.hasMatch(widget.accountId!)) {
      _query = _build();
    }
  }

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  SessionsQuery _build() => (
    accountType: _type,
    accountId: PersianFormat.toLatinDigits(_id.text.trim()).toLowerCase(),
    includeRevoked: _includeRevoked,
    page: _page,
  );

  void _lookup() {
    final id = PersianFormat.toLatinDigits(_id.text.trim());
    if (!_uuidRe.hasMatch(id)) {
      setState(() => _idError = id.isEmpty ? S.vRequired : S.vUuid);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _idError = null;
      _page = 1;
      _query = _build();
    });
  }

  void _refreshQuery() {
    if (_query == null) return;
    setState(() => _query = _build());
  }

  Future<void> _revokeAll() async {
    final q = _query;
    if (q == null) return;
    final ok = await showConfirmDialog(
      context,
      title: S.sessionsRevokeAll,
      body: S.sessionsRevokeAllBody,
      confirmLabel: S.sessionsRevokeAll,
      destructive: true,
    );
    if (!ok) return;
    try {
      final res = await ref
          .read(securityRepositoryProvider)
          .revokeAccount(q.accountType, q.accountId);
      ref.invalidate(sessionsProvider);
      if (mounted) {
        Toasts.success(
          context,
          '${res.message} ${tr(S.sessionsRevokedCount, {'count': PersianFormat.number(res.data)})}',
        );
      }
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    }
  }

  Future<void> _revoke(DeviceSession s) async {
    final ok = await showConfirmDialog(
      context,
      title: S.sessionRevoke,
      body: S.sessionRevokeBody,
      confirmLabel: S.sessionRevoke,
      destructive: true,
    );
    if (!ok) return;
    try {
      final res = await ref
          .read(securityRepositoryProvider)
          .revokeSession(s.id);
      ref.invalidate(sessionsProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 48),
      children: [
        FCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                S.sessionsLookupBody,
                style: context.theme.typography.body.xs.copyWith(
                  color: context.theme.colors.mutedForeground,
                  height: 1.7,
                ),
              ),
              const Gap(12),
              FSelect<String>(
                items: {
                  Labels.accountType('user'): 'user',
                  Labels.accountType('admin'): 'admin',
                },
                label: const Text(S.sessionsAccountType),
                control: FSelectControl.lifted(
                  value: _type,
                  onChange: (v) => setState(() => _type = v ?? 'user'),
                ),
              ),
              const Gap(12),
              AppTextField(
                controller: _id,
                label: S.sessionsAccountId,
                hint: '3d701d53-8759-4616-bedc-ddb2b4043d79',
                ltr: true,
                error: _idError,
                textInputAction: TextInputAction.search,
                onSubmit: (_) => _lookup(),
              ),
              const Gap(12),
              FSwitch(
                label: const Text(S.sessionsIncludeRevoked),
                value: _includeRevoked,
                onChange: (v) {
                  setState(() {
                    _includeRevoked = v;
                    _page = 1;
                  });
                  _refreshQuery();
                },
              ),
              const Gap(14),
              FButton(
                prefix: const Icon(FLucideIcons.search),
                onPress: _lookup,
                child: const Text(S.sessionsShow),
              ),
            ],
          ),
        ),
        if (q != null) ...[
          const Gap(16),
          AsyncBody(
            value: ref.watch(sessionsProvider(q)),
            onRetry: () => ref.invalidate(sessionsProvider(q)),
            data: (page) {
              if (page.items.isEmpty) {
                return const EmptyView(
                  icon: FLucideIcons.monitorSmartphone,
                  title: S.sessionsEmpty,
                );
              }
              final anyActive = page.items.any((s) => !s.isRevoked);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in page.items) ...[
                    _SessionCard(session: s, onRevoke: () => _revoke(s)),
                    const Gap(10),
                  ],
                  PagerBar(
                    pagination: page.pagination,
                    onPage: (p) => setState(() {
                      _page = p;
                      _query = _build();
                    }),
                  ),
                  if (anyActive) ...[
                    const Gap(16),
                    FButton(
                      variant: FButtonVariant.destructive,
                      prefix: const Icon(FLucideIcons.logOut),
                      onPress: _revokeAll,
                      child: const Text(S.sessionsRevokeAll),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.onRevoke});

  final DeviceSession session;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final s = session;
    final platform = [?s.os, ?s.osVersion].join(' ');
    Widget row(String label, String? value, {bool ltr = false}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Text(
            label,
            style: t.typography.body.xs.copyWith(
              color: t.colors.mutedForeground,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value ?? '—',
              textDirection: ltr ? TextDirection.ltr : null,
              textAlign: TextAlign.end,
              style: t.typography.body.xs,
            ),
          ),
        ],
      ),
    );
    return FCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                FLucideIcons.smartphone,
                size: 18,
                color: s.isRevoked ? t.colors.mutedForeground : AppColors.blue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.deviceName ?? S.sessionUnknownDevice,
                  style: t.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (s.current)
                const Padding(
                  padding: EdgeInsetsDirectional.only(end: 6),
                  child: StatusPill(S.sessionCurrent, tone: Tone.info),
                ),
              StatusPill(
                s.isRevoked ? S.sessionRevoked : S.sessionActive,
                tone: s.isRevoked ? Tone.neutral : Tone.success,
              ),
            ],
          ),
          if (platform.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              platform,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.end,
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          ],
          row(S.sessionIp, s.ip, ltr: true),
          row(S.sessionLastIp, s.lastIp, ltr: true),
          row(S.sessionLoginAt, PersianFormat.dateTime(s.loginAt)),
          row(S.sessionLastActive, PersianFormat.dateTime(s.lastActiveAt)),
          if (s.appVersion != null)
            row(S.sessionAppVersion, PersianFormat.digits(s.appVersion)),
          if (s.isRevoked)
            row(S.sessionRevokedAt, PersianFormat.dateTime(s.revokedAt)),
          if (!s.isRevoked) ...[
            const SizedBox(height: 12),
            FButton(
              variant: FButtonVariant.outline,
              size: FButtonSizeVariant.sm,
              prefix: const Icon(FLucideIcons.logOut),
              onPress: onRevoke,
              child: const Text(S.sessionRevoke),
            ),
          ],
        ],
      ),
    );
  }
}
