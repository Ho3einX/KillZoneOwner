import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/data/staff_account.dart';
import '../data/staff_repository.dart';
import 'create_admin_sheet.dart';

enum _StaffTab { admins, roles, permissions }

/// Staff hub: admins (`GET /owner/admins`), roles (`GET /owner/roles`) and
/// the permission catalog (`GET /owner/permissions`).
class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  _StaffTab _tab = _StaffTab.admins;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: S.staffTitle,
      refreshable: true,
      actions: [
        if (_tab == _StaffTab.admins)
          HeaderAction(
            icon: AppIcons.userAdd,
            semanticsLabel: S.adminCreate,
            onPress: () => showCreateAdminSheet(context),
          ),
        if (_tab == _StaffTab.roles)
          HeaderAction(
            icon: AppIcons.add,
            semanticsLabel: S.roleCreate,
            onPress: () => context.push(Routes.roleNew),
          ),
      ],
      bottom: AppSegmented<_StaffTab>(
        value: _tab,
        segments: const {
          _StaffTab.admins: S.adminsTitle,
          _StaffTab.roles: S.rolesTitle,
          _StaffTab.permissions: S.rolePermissions,
        },
        onChanged: (t) => setState(() => _tab = t),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: switch (_tab) {
          _StaffTab.admins => const _AdminsTab(key: ValueKey('admins')),
          _StaffTab.roles => const _RolesTab(key: ValueKey('roles')),
          _StaffTab.permissions => const _PermissionsTab(
            key: ValueKey('permissions'),
          ),
        },
      ),
    );
  }
}

// ── Admins ──────────────────────────────────────────────────────────────────

class _AdminsTab extends ConsumerStatefulWidget {
  const _AdminsTab({super.key});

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
    return PageRefresher(
      onRefresh: () => ref.refresh(adminsProvider(_query).future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilterChips<String?>(
            value: _status,
            options: {
              null: S.all,
              'active': Labels.adminStatus('active'),
              'disabled': Labels.adminStatus('disabled'),
            },
            onChanged: (s) => setState(() {
              _status = s;
              _page = 1;
            }),
          ),
          const Gap(14),
          AsyncBody(
            value: value,
            onRetry: () => ref.invalidate(adminsProvider(_query)),
            data: (page) {
              if (page.items.isEmpty) {
                return EmptyView(
                  icon: AppIcons.users,
                  title: _status == null ? S.adminsEmpty : S.emptyFiltered,
                  action: _status == null
                      ? AppButton(
                          size: AppButtonSize.medium,
                          mainAxisSize: MainAxisSize.min,
                          prefix: const Icon(AppIcons.userAdd),
                          onPress: () => showCreateAdminSheet(context),
                          child: const Text(S.adminCreate),
                        )
                      : null,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSection(
                    margin: const EdgeInsets.only(bottom: 8),
                    dividerIndent: 70,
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

  AppTile _adminTile(BuildContext context, StaffAccount a) => AppTile(
    prefix: InitialsAvatar(name: a.username, dimmed: !a.isActive),
    title: Text(
      a.username,
      textDirection: TextDirection.ltr,
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    subtitle: Text(
      [
        a.role == null ? S.noRole : Labels.roleName(a.role!.name),
        if (a.email != null) a.email!,
      ].join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    details: a.isActive
        ? null
        : StatusPill(Labels.adminStatus(a.status), tone: Tone.danger),
    chevron: true,
    onPress: () => context.push(Routes.admin(a.id)),
  );
}

// ── Roles ───────────────────────────────────────────────────────────────────

class _RolesTab extends ConsumerWidget {
  const _RolesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(rolesProvider);
    return PageRefresher(
      onRefresh: () => ref.refresh(rolesProvider.future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(rolesProvider),
        data: (roles) => roles.isEmpty
            ? EmptyView(
                icon: AppIcons.role,
                title: S.rolesEmpty,
                action: AppButton(
                  size: AppButtonSize.medium,
                  mainAxisSize: MainAxisSize.min,
                  onPress: () => context.push(Routes.roleNew),
                  child: const Text(S.roleCreate),
                ),
              )
            : AppSection(
                children: [
                  for (final r in roles)
                    AppTile(
                      prefix: IconBadge(
                        icon: AppIcons.role,
                        color: r.isBuiltin ? AppColors.gray : AppColors.indigo,
                      ),
                      title: Text(Labels.roleName(r.name)),
                      subtitle: Text(
                        '${tr(S.roleAdminsCount, {'count': PersianFormat.number(r.adminsCount)})} · '
                        '${PersianFormat.number(r.permissions.length)} ${S.rolePermissions}',
                      ),
                      details: r.isBuiltin
                          ? const StatusPill(S.roleBuiltin)
                          : null,
                      chevron: true,
                      onPress: () => context.push(Routes.role(r.id)),
                    ),
                ],
              ),
      ),
    );
  }
}

// ── Permission catalog ──────────────────────────────────────────────────────

class _PermissionsTab extends ConsumerWidget {
  const _PermissionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(permissionsProvider);
    return PageRefresher(
      onRefresh: () => ref.refresh(permissionsProvider.future),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InfoBanner(S.permissionOwnerOnlyNote),
          const Gap(6),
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
                  for (final entry in byModule.entries)
                    AppSection(
                      label: Text(Labels.permissionModule(entry.key)),
                      children: [
                        for (final p in entry.value)
                          AppTile(
                            title: Text(Labels.permission(p.code)),
                            subtitle: Text(
                              p.code,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.end,
                              style: AppText.caption.copyWith(
                                color: AppColors.tertiaryLabel,
                              ),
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
              );
            },
          ),
        ],
      ),
    );
  }
}
