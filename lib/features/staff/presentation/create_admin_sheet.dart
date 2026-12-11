import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../data/staff_repository.dart';
import 'role_select.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Opens the "add admin" sheet — `POST /owner/admins`.
Future<void> showCreateAdminSheet(BuildContext context) => showAppSheet<void>(
  context,
  title: S.adminCreate,
  builder: (_) => const _CreateAdminForm(),
);

class _CreateAdminForm extends ConsumerStatefulWidget {
  const _CreateAdminForm();

  @override
  ConsumerState<_CreateAdminForm> createState() => _CreateAdminFormState();
}

class _CreateAdminFormState extends ConsumerState<_CreateAdminForm> {
  final _email = TextEditingController();
  int? _roleId;
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (email.isEmpty || !_emailRe.hasMatch(email)) {
      setState(
        () => _errors = FormErrors(
          fields: {'email': email.isEmpty ? S.vRequired : S.vEmail},
        ),
      );
      return;
    }
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    try {
      final res = await ref
          .read(staffRepositoryProvider)
          .createAdmin(email: email, roleId: _roleId);
      ref.invalidate(adminsProvider);
      ref.invalidate(rolesProvider);
      if (!mounted) return;
      Toasts.success(context, res.message);
      Navigator.of(context).pop();
      context.push(Routes.admin(res.data.id));
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'email', 'role_id'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const InfoBanner(S.adminCreateBody),
      if (_errors.general != null) ErrorBanner(_errors.general!),
      AppTextField(
        controller: _email,
        label: S.adminEmail,
        hint: 'name@example.com',
        keyboardType: TextInputType.emailAddress,
        ltr: true,
        autofocus: true,
        error: _errors['email'],
      ),
      const Gap(14),
      RoleSelect(
        value: _roleId,
        label: S.adminRoleOptional,
        error: _errors['role_id'],
        onChange: (v) => setState(() => _roleId = v),
      ),
      const Gap(20),
      LoadingButton(label: S.create, loading: _busy, onPress: _submit),
    ],
  );
}
