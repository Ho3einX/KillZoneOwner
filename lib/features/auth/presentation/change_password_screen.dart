import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/state_views.dart';
import '../application/auth_controller.dart';

/// Client-side mirror of the server `password` rule:
/// ≥12 chars with letters and digits.
String? validateNewPassword(String current, String next) {
  if (next.isEmpty) return S.vRequired;
  final hasLetter = RegExp('[A-Za-z]').hasMatch(next);
  final hasDigit = RegExp('[0-9]').hasMatch(next);
  if (next.runes.length < 12 || !hasLetter || !hasDigit) {
    return S.vPasswordWeak;
  }
  if (next == current) return S.vPasswordSame;
  return null;
}

/// `POST /admin/auth/change-password`. Used both for a forced change (the
/// API returns 403 `must_change_password`) and voluntarily from "More".
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, this.forced = false});

  final bool forced;

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final fields = <String, String>{};
    if (_current.text.isEmpty) fields['current_password'] = S.vRequired;
    final pw = validateNewPassword(_current.text, _next.text);
    if (pw != null) fields['new_password'] = pw;
    if (_repeat.text != _next.text) fields['repeat'] = S.vPasswordMismatch;
    if (fields.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: fields));
      return;
    }
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    try {
      final msg = await ref
          .read(authControllerProvider.notifier)
          .changePassword(_current.text, _next.text);
      if (!mounted) return;
      Toasts.success(context, msg);
      if (!widget.forced && context.canPop()) context.pop();
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'current_password', 'new_password'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoBanner(
            widget.forced ? S.changePasswordForcedBody : S.changePasswordHint,
            icon: widget.forced ? AppIcons.key : AppIcons.info,
          ),
          if (widget.forced) const InfoBanner(S.changePasswordHint),
          if (_errors.general != null) ErrorBanner(_errors.general!),
          const Gap(6),
          AppTextField.password(
            controller: _current,
            label: S.currentPassword,
            error: _errors['current_password'],
          ),
          const Gap(16),
          AppTextField.password(
            controller: _next,
            label: S.newPassword,
            autofillHints: const [AutofillHints.newPassword],
            error: _errors['new_password'],
          ),
          const Gap(16),
          AppTextField.password(
            controller: _repeat,
            label: S.repeatNewPassword,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmit: (_) => _submit(),
            error: _errors['repeat'],
          ),
          const Gap(26),
          LoadingButton(
            label: S.changePassword,
            loading: _busy,
            onPress: _submit,
          ),
          if (widget.forced) ...[
            const Gap(8),
            AppButton(
              variant: AppButtonVariant.ghost,
              onPress: () => ref.read(authControllerProvider.notifier).logout(),
              child: const Text(S.logout),
            ),
          ],
        ],
      ),
    );
    return AppPage(
      title: widget.forced ? S.changePasswordForcedTitle : S.changePassword,
      nested: !widget.forced,
      maxWidth: Insets.maxFormWidth,
      child: body,
    );
  }
}
