import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_envelope.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../../more/more_screen.dart' show PermissionChips;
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
            const Gap(22),
            AppButton(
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
      maxWidth: 1000,
      onRefresh: () => ref.refresh(adminProvider(widget.id).future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(adminProvider(widget.id)),
        data: (a) => _body(context, a),
      ),
    );
  }

  Widget _body(BuildContext context, StaffAccount a) {
    final info = [
      AppSection(
        label: const Text(S.account),
        children: [
          infoTile(
            context,
            label: S.email,
            value: a.email ?? '—',
            icon: AppIcons.mail,
            ltrValue: true,
          ),
          infoTile(
            context,
            label: S.role,
            value: a.role == null ? S.noRole : Labels.roleName(a.role!.name),
            icon: AppIcons.role,
          ),
          infoTile(
            context,
            label: S.lastLogin,
            value: a.lastLoginAt == null
                ? S.neverLoggedIn
                : PersianFormat.dateTime(a.lastLoginAt),
            icon: AppIcons.clock,
          ),
          infoTile(
            context,
            label: S.createdAt,
            value: PersianFormat.date(a.createdAt),
            icon: AppIcons.calendar,
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 16, bottom: 7),
        child: Text(
          S.adminPermissions,
          style: AppText.footnote.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      if (a.permissions.isEmpty)
        AppCard(
          child: Text(
            S.adminNoPermissions,
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabel,
            ),
          ),
        )
      else
        PermissionChips(codes: a.permissions),
      const Gap(Insets.section),
    ];

    final actions = [
      AppSection(
        label: const Text(S.details),
        children: [
          navTile(
            context,
            title: S.adminChangeRole,
            icon: AppIcons.role,
            iconColor: AppColors.indigo,
            onPress: _busy ? () {} : () => _changeRole(a),
          ),
          navTile(
            context,
            title: S.adminSessions,
            icon: AppIcons.devices,
            iconColor: AppColors.purple,
            onPress: () => context.push(Routes.sessionsFor('admin', a.id)),
          ),
          navTile(
            context,
            title: S.adminResetPassword,
            icon: AppIcons.undo,
            iconColor: AppColors.orange,
            onPress: _busy ? () {} : () => _resetPassword(a),
          ),
        ],
      ),
      AppSection(
        children: [
          AppTile(
            prefix: _busy
                ? const Spinner(radius: 9)
                : Icon(
                    a.isActive ? AppIcons.userX : AppIcons.userCheck,
                    color: a.isActive ? AppColors.red : AppColors.green,
                  ),
            title: Text(
              a.isActive ? S.adminDisable : S.adminEnable,
              style: TextStyle(
                color: a.isActive ? AppColors.red : AppColors.green,
              ),
            ),
            chevron: false,
            onPress: _busy ? null : () => _toggleStatus(a),
          ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 24),
          child: Column(
            children: [
              InitialsAvatar(name: a.username, size: 84, dimmed: !a.isActive),
              const Gap(12),
              Text(
                a.username,
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: AppText.title2,
              ),
              const Gap(6),
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  StatusPill(
                    Labels.adminStatus(a.status),
                    tone: a.isActive ? Tone.success : Tone.danger,
                  ),
                  if (a.mustChangePassword)
                    const StatusPill(S.adminMustChange, tone: Tone.warning),
                ],
              ),
            ],
          ),
        ),
        TwoColumn(start: info, end: actions),
      ],
    );
  }
}
