import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/state_views.dart';
import '../data/staff_repository.dart';

/// Create (`POST /owner/roles`) or edit (`PATCH /owner/roles/{id}`) a role,
/// delete it (`DELETE /owner/roles/{id}`); permissions come from
/// `GET /owner/permissions`.
class RoleEditorScreen extends ConsumerWidget {
  const RoleEditorScreen({super.key, this.roleId});

  /// Null when creating a new role.
  final int? roleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perms = ref.watch(permissionsProvider);
    final roles = roleId == null ? null : ref.watch(rolesProvider);
    final title = roleId == null ? S.roleCreate : S.roleEdit;

    Widget content;
    if (perms.hasError || (roles?.hasError ?? false)) {
      content = ErrorView(
        error: perms.error ?? roles!.error!,
        onRetry: () {
          ref.invalidate(permissionsProvider);
          ref.invalidate(rolesProvider);
        },
      );
    } else if (!perms.hasValue || (roles != null && !roles.hasValue)) {
      content = const LoadingView();
    } else {
      Role? role;
      if (roles != null) {
        for (final r in roles.requireValue) {
          if (r.id == roleId) role = r;
        }
        if (role == null) {
          content = const EmptyView(
            icon: FLucideIcons.keyRound,
            title: S.errorTitle,
            message: S.roleNotFound,
          );
          return AppPage(title: title, nested: true, child: content);
        }
      }
      content = _RoleForm(
        key: ValueKey(role?.id),
        role: role,
        permissions: perms.requireValue,
      );
    }
    return AppPage(title: title, nested: true, child: content);
  }
}

class _RoleForm extends ConsumerStatefulWidget {
  const _RoleForm({super.key, required this.role, required this.permissions});

  final Role? role;
  final List<Permission> permissions;

  @override
  ConsumerState<_RoleForm> createState() => _RoleFormState();
}

class _RoleFormState extends ConsumerState<_RoleForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late Set<String> _selected;
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  Role? get _role => widget.role;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _role?.name ?? '');
    _description = TextEditingController(text: _role?.description ?? '');
    _selected = {...?_role?.permissions};
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Map<String, String> _validate() {
    final name = _name.text.trim();
    return {
      if (name.isEmpty) 'name': S.vRequired,
      if (name.isNotEmpty && name.runes.length < 2)
        'name': tr(S.vMinLength, {'min': PersianFormat.digits(2)}),
      if (name.runes.length > 100)
        'name': tr(S.vMaxLength, {'max': PersianFormat.digits(100)}),
      if (_description.text.runes.length > 500)
        'description': tr(S.vMaxLength, {'max': PersianFormat.digits(500)}),
      if (_role == null && _selected.isEmpty)
        'permissions': S.vPermissionsRequired,
    };
  }

  Future<void> _save() async {
    final local = _validate();
    if (local.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: local));
      return;
    }
    final repo = ref.read(staffRepositoryProvider);
    final name = _name.text.trim();
    final description = _description.text.trim();
    final perms = _selected.toList()..sort();
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    try {
      final String message;
      if (_role == null) {
        final res = await repo.createRole(
          name: name,
          description: description.isEmpty ? null : description,
          permissions: perms,
        );
        message = res.message;
      } else {
        final before = {..._role!.permissions};
        final permsChanged =
            before.length != _selected.length || !before.containsAll(_selected);
        final res = await repo.updateRole(
          _role!.id,
          name: name != _role!.name ? name : null,
          description: description != (_role!.description ?? '')
              ? description
              : null,
          permissions: permsChanged ? perms : null,
        );
        message = res.message;
      }
      ref.invalidate(rolesProvider);
      if (!mounted) return;
      Toasts.success(context, message);
      context.pop();
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'name', 'description', 'permissions'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showConfirmDialog(
      context,
      title: S.roleDelete,
      body: S.roleDeleteBody,
      confirmLabel: S.delete,
      destructive: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      final res = await ref.read(staffRepositoryProvider).deleteRole(_role!.id);
      ref.invalidate(rolesProvider);
      if (!mounted) return;
      Toasts.success(context, res.message);
      context.pop();
    } on ApiException catch (e) {
      if (mounted) Toasts.error(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final byModule = <String, List<Permission>>{};
    for (final p in widget.permissions) {
      byModule.putIfAbsent(p.module, () => []).add(p);
    }
    final t = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_role?.isBuiltin ?? false) const InfoBanner(S.roleBuiltinNote),
        if (_errors.general != null) ErrorBanner(_errors.general!),
        AppTextField(
          controller: _name,
          label: S.roleName,
          error: _errors['name'],
        ),
        const Gap(14),
        AppTextField(
          controller: _description,
          label: '${S.roleDescription} (${S.optional})',
          maxLines: 3,
          textInputAction: TextInputAction.newline,
          error: _errors['description'],
        ),
        SectionTitle(
          S.rolePermissions,
          trailing: Text(
            tr(S.selectedCount, {
              'count': PersianFormat.number(_selected.length),
            }),
            style: t.typography.body.xs.copyWith(color: AppColors.blue),
          ),
        ),
        if (_errors['permissions'] != null)
          ErrorBanner(_errors['permissions']!),
        for (final entry in byModule.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Text(
              Labels.permissionModule(entry.key),
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          ),
          FTileGroup(
            children: [
              for (final p in entry.value)
                FTile(
                  enabled: !p.ownerOnly,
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
                  suffix: _selected.contains(p.code)
                      ? const Icon(FLucideIcons.check, color: AppColors.blue)
                      : const SizedBox(width: 24),
                  onPress: p.ownerOnly
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _selected.contains(p.code)
                                ? _selected.remove(p.code)
                                : _selected.add(p.code);
                          });
                        },
                ),
            ],
          ),
        ],
        const Gap(24),
        LoadingButton(
          label: _role == null ? S.create : S.saveChanges,
          loading: _busy,
          onPress: _save,
        ),
        if (_role != null && !_role!.isBuiltin) ...[
          const Gap(10),
          FButton(
            variant: FButtonVariant.destructive,
            onPress: _busy ? null : _delete,
            prefix: const Icon(FLucideIcons.trash2),
            child: const Text(S.roleDelete),
          ),
        ],
      ],
    );
  }
}
