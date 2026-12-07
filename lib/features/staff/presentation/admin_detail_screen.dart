import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/data/staff_account.dart';
import '../data/staff_repository.dart';
import 'role_select.dart';

/// Admin detail — `GET /owner/admins/{id}` with role change (`PATCH`),
/// disable / enable, temporary password reset and a link to the admin's
/// sessions (`GET /owner/sessions?account_type=admin`).
class AdminDetailScreen extends ConsumerStatefulWidget {
  const AdminDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AdminDetailScreen> createState() => _AdminDetailScreenState();
}

class _AdminDetailScreenState extends ConsumerState<AdminDetailScreen> {
  bool _busy = false;

  StaffRepository get _repo => ref.read(staffRepositoryProvider);

  Future<void> _run(
    Future<ApiResult<Object?>> Function() action, {
    bool refreshRoles = false,
  }) async {
    setState(() => _busy = true);
    try {
      final res = await action();
      ref.invalidate(adminProvider(widget.id));
      ref.invalidate(adminsProvider);
      if (refreshRoles) ref.invalidate(rolesProvider);
      if (mounted) Toasts.success(context, res.message);
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleStatus(StaffAccount a) async {
    final disable = a.isActive;
    final ok = await showConfirmDialog(
      context,
      title: disable ? S.adminDisable : S.adminEnable,
      body: disable ? S.adminDisableBody : S.adminEnableBody,
      confirmLabel: disable ? S.adminDisable : S.adminEnable,
      destructive: disable,
    );
    if (!ok) return;
    await _run(
      () => disable ? _repo.disableAdmin(a.id) : _repo.enableAdmin(a.id),
    );
  }

  Future<void> _resetPassword(StaffAccount a) async {
    final ok = await showConfirmDialog(
      context,
      title: S.adminResetPassword,
      body: S.adminResetPasswordBody,
      confirmLabel: S.adminResetPassword,
      destructive: true,
    );
    if (!ok) return;
    await _run(() => _repo.resetAdminPassword(a.id));
  }

  Future<void> _changeRole(StaffAccount a) async {
    int? selected = a.role?.id;
    final confirmed = await showAppSheet<bool>(
      context,
      title: S.adminChangeRole,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RoleSelect(
              value: selected,
              onChange: (v) => setSheet(() => selected = v),
            ),
            const Gap(20),
            FButton(
              onPress: () => Navigator.of(ctx).pop(true),
              child: const Text(S.save),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || selected == a.role?.id) return;
    await _run(() => _repo.updateAdminRole(a.id, selected), refreshRoles: true);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(adminProvider(widget.id));
    return AppPage(
      title: S.adminDetail,
      nested: true,
      onRefresh: () => ref.refresh(adminProvider(widget.id).future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(adminProvider(widget.id)),
        data: (a) => _body(context, a),
      ),
    );
  }

  Widget _body(BuildContext context, StaffAccount a) {
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Gap(8),
        Center(
          child: CircleAvatar(
            radius: 34,
            backgroundColor: a.isActive
                ? AppColors.blueSoft
                : AppColors.redSoft,
            child: Icon(
              FLucideIcons.userCog,
              size: 30,
              color: a.isActive ? AppColors.blue : AppColors.red,
            ),
          ),
        ),
        const Gap(12),
        Text(
          a.username,
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: t.typography.body.xl.copyWith(fontWeight: FontWeight.w700),
        ),
        const Gap(8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            StatusPill(
              Labels.adminStatus(a.status),
              tone: a.isActive ? Tone.success : Tone.danger,
            ),
            if (a.mustChangePassword) ...[
              const SizedBox(width: 6),
              const StatusPill(S.adminMustChange, tone: Tone.warning),
            ],
          ],
        ),
        const SectionTitle(S.account),
        FTileGroup(
          children: [
            infoTile(
              context,
              label: S.email,
              value: a.email ?? '—',
              icon: FLucideIcons.mail,
              ltrValue: true,
            ),
            infoTile(
              context,
              label: S.role,
              value: a.role == null ? S.noRole : Labels.roleName(a.role!.name),
              icon: FLucideIcons.keyRound,
            ),
            infoTile(
              context,
              label: S.lastLogin,
              value: a.lastLoginAt == null
                  ? S.neverLoggedIn
                  : PersianFormat.dateTime(a.lastLoginAt),
              icon: FLucideIcons.clock,
            ),
            infoTile(
              context,
              label: S.createdAt,
              value: PersianFormat.date(a.createdAt),
              icon: FLucideIcons.calendar,
            ),
          ],
        ),
        const SectionTitle(S.adminPermissions),
        if (a.permissions.isEmpty)
          Text(
            S.adminNoPermissions,
            style: t.typography.body.sm.copyWith(
              color: t.colors.mutedForeground,
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in a.permissions)
                FBadge(
                  variant: FBadgeVariant.secondary,
                  child: Text(Labels.permission(p)),
                ),
            ],
          ),
        const SectionTitle(S.details),
        FTileGroup(
          enabled: !_busy,
          children: [
            navTile(
              context,
              title: S.adminChangeRole,
              icon: FLucideIcons.keyRound,
              onPress: () => _changeRole(a),
            ),
            navTile(
              context,
              title: S.adminSessions,
              icon: FLucideIcons.monitorSmartphone,
              iconColor: AppColors.purple,
              onPress: () => context.push(Routes.sessionsFor('admin', a.id)),
            ),
            navTile(
              context,
              title: S.adminResetPassword,
              icon: FLucideIcons.rotateCcw,
              iconColor: AppColors.orange,
              onPress: () => _resetPassword(a),
            ),
          ],
        ),
        const Gap(20),
        LoadingButton(
          label: a.isActive ? S.adminDisable : S.adminEnable,
          icon: a.isActive ? FLucideIcons.userX : FLucideIcons.userCheck,
          loading: _busy,
          variant: a.isActive
              ? FButtonVariant.destructive
              : FButtonVariant.primary,
          onPress: () => _toggleStatus(a),
        ),
      ],
    );
  }
}
