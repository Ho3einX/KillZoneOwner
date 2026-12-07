import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/data/staff_account.dart';
import '../data/staff_repository.dart';
import 'create_admin_sheet.dart';

/// Staff hub: admins (`GET /owner/admins`), roles (`GET /owner/roles`) and
/// the permission catalog (`GET /owner/permissions`).
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: S.staffTitle,
      scrollable: false,
      actions: [
        if (_tab == 0)
          FHeaderAction(
            icon: const Icon(FLucideIcons.userPlus),
            semanticsLabel: S.adminCreate,
            onPress: () => showCreateAdminSheet(context),
          ),
        if (_tab == 1)
          FHeaderAction(
            icon: const Icon(FLucideIcons.plus),
            semanticsLabel: S.roleCreate,
            onPress: () => context.push(Routes.roleNew),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Insets.page, 8, Insets.page, 0),
        child: FTabs(
          expands: true,
          control: FTabControl.lifted(
            index: _tab,
            onChange: (i) {
              HapticFeedback.selectionClick();
              setState(() => _tab = i);
            },
          ),
          children: const [
            FTabEntry(label: Text(S.adminsTitle), child: _AdminsTab()),
            FTabEntry(label: Text(S.rolesTitle), child: _RolesTab()),
            FTabEntry(label: Text(S.rolePermissions), child: _PermissionsTab()),
          ],
        ),
      ),
    );
  }
}

// ── Admins ──────────────────────────────────────────────────────────────────

class _AdminsTab extends ConsumerStatefulWidget {
  const _AdminsTab();

  @override
  ConsumerState<_AdminsTab> createState() => _AdminsTabState();
}

class _AdminsTabState extends ConsumerState<_AdminsTab> {
  String? _status;
  int _page = 1;

  AdminsQuery get _query => (status: _status, page: _page);

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(adminsProvider(_query));
    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () => ref.refresh(adminsProvider(_query).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.only(top: 12, bottom: 48),
        children: [
          _StatusFilter(
            value: _status,
            onChange: (s) => setState(() {
              _status = s;
              _page = 1;
            }),
          ),
          const Gap(12),
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(adminsProvider(_query)),
            data: (page) {
              if (page.items.isEmpty) {
                return EmptyView(
                  icon: FLucideIcons.users,
                  title: _status == null ? S.adminsEmpty : S.emptyFiltered,
                  action: _status == null
                      ? FButton(
                          mainAxisSize: MainAxisSize.min,
                          prefix: const Icon(FLucideIcons.userPlus),
                          onPress: () => showCreateAdminSheet(context),
                          child: const Text(S.adminCreate),
                        )
                      : null,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FTileGroup(
                    children: [
                      for (final a in page.items) _adminTile(context, a),
                    ],
                  ),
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

  FTile _adminTile(BuildContext context, StaffAccount a) => FTile(
    prefix: CircleAvatar(
      radius: 18,
      backgroundColor: a.isActive ? AppColors.blueSoft : AppColors.redSoft,
      child: Icon(
        FLucideIcons.userCog,
        size: 18,
        color: a.isActive ? AppColors.blue : AppColors.red,
      ),
    ),
    title: Text(a.username, textDirection: TextDirection.ltr),
    subtitle: Text(
      [
        a.email ?? '—',
        a.role == null ? S.noRole : Labels.roleName(a.role!.name),
      ].join(' · '),
      overflow: TextOverflow.ellipsis,
    ),
    details: StatusPill(
      Labels.adminStatus(a.status),
      tone: a.isActive ? Tone.success : Tone.danger,
    ),
    suffix: Icon(forwardIcon(context)),
    onPress: () => context.push(Routes.admin(a.id)),
  );
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.value, required this.onChange});

  final String? value;
  final ValueChanged<String?> onChange;

  @override
  Widget build(BuildContext context) {
    Widget chip(String? v, String label) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: FButton(
        variant: value == v ? FButtonVariant.primary : FButtonVariant.outline,
        size: FButtonSizeVariant.sm,
        mainAxisSize: MainAxisSize.min,
        onPress: () {
          HapticFeedback.selectionClick();
          onChange(v);
        },
        child: Text(label),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip(null, S.all),
          chip('active', Labels.adminStatus('active')),
          chip('disabled', Labels.adminStatus('disabled')),
        ],
      ),
    );
  }
}

// ── Roles ───────────────────────────────────────────────────────────────────

class _RolesTab extends ConsumerWidget {
  const _RolesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(rolesProvider);
    return RefreshIndicator(
      color: AppColors.blue,
      onRefresh: () => ref.refresh(rolesProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.only(top: 12, bottom: 48),
        children: [
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(rolesProvider),
            data: (roles) => roles.isEmpty
                ? EmptyView(
                    icon: FLucideIcons.keyRound,
                    title: S.rolesEmpty,
                    action: FButton(
                      mainAxisSize: MainAxisSize.min,
                      onPress: () => context.push(Routes.roleNew),
                      child: const Text(S.roleCreate),
                    ),
                  )
                : FTileGroup(
                    children: [
                      for (final r in roles)
                        FTile(
                          prefix: const Icon(FLucideIcons.keyRound),
                          title: Text(Labels.roleName(r.name)),
                          subtitle: Text(
                            '${tr(S.roleAdminsCount, {'count': PersianFormat.number(r.adminsCount)})} · '
                            '${PersianFormat.number(r.permissions.length)} ${S.rolePermissions}',
                          ),
                          details: r.isBuiltin
                              ? FBadge(
                                  variant: FBadgeVariant.secondary,
                                  child: Text(S.roleBuiltin),
                                )
                              : null,
                          suffix: Icon(forwardIcon(context)),
                          onPress: () => context.push(Routes.role(r.id)),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Permission catalog ──────────────────────────────────────────────────────

class _PermissionsTab extends ConsumerWidget {
  const _PermissionsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(permissionsProvider);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 12, bottom: 48),
      children: [
        const InfoBanner(S.permissionOwnerOnlyNote),
        AsyncBody(
          value: value,
          onRetry: () => ref.invalidate(permissionsProvider),
          data: (perms) {
            final byModule = <String, List<Permission>>{};
            for (final p in perms) {
              byModule.putIfAbsent(p.module, () => []).add(p);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in byModule.entries) ...[
                  SectionTitle(Labels.permissionModule(entry.key)),
                  FTileGroup(
                    children: [
                      for (final p in entry.value)
                        FTile(
                          title: Text(Labels.permission(p.code)),
                          subtitle: Text(
                            p.code,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.end,
                          ),
                          details: p.ownerOnly
                              ? const StatusPill(
                                  S.permissionOwnerOnly,
                                  tone: Tone.warning,
                                )
                              : null,
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
