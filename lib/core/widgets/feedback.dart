import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_exception.dart';
import '../l10n/fa.dart';
import '../theme/app_theme.dart';

/// Toast helpers (ForUI toaster).
abstract final class Toasts {
  static void success(BuildContext context, String message) {
    HapticFeedback.lightImpact();
    showFToast(
      context: context,
      icon: const Icon(FLucideIcons.circleCheck, color: AppColors.green),
      title: Text(message),
      duration: const Duration(seconds: 4),
    );
  }

  static void error(BuildContext context, Object error) {
    HapticFeedback.heavyImpact();
    final message = error is ApiException ? error.message : S.errUnknown;
    showFToast(
      context: context,
      variant: FToastVariant.destructive,
      icon: const Icon(FLucideIcons.circleAlert),
      title: Text(message),
      duration: const Duration(seconds: 6),
    );
  }
}

/// Shared dialog chrome: title, body and vertical actions.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.style,
    required this.animation,
    required this.title,
    this.body,
    this.content,
    required this.actions,
  });

  final FDialogStyle style;
  final Animation<double> animation;
  final String title;
  final String? body;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return FDialog(
      style: style,
      animation: animation,
      builder: (context, style) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: t.typography.body.lg.copyWith(fontWeight: FontWeight.w700),
            ),
            if (body != null) ...[
              const SizedBox(height: 10),
              Text(
                body!,
                style: t.typography.body.sm.copyWith(
                  color: t.colors.mutedForeground,
                  height: 1.7,
                ),
              ),
            ],
            if (content != null) ...[const SizedBox(height: 16), content!],
            const SizedBox(height: 20),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              actions[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks the user to confirm an action. Resolves to true when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  String confirmLabel = S.confirm,
  bool destructive = false,
}) async {
  final result = await showFDialog<bool>(
    context: context,
    builder: (context, style, animation) => AppDialog(
      style: style,
      animation: animation,
      title: title,
      body: body,
      actions: [
        FButton(
          variant: destructive
              ? FButtonVariant.destructive
              : FButtonVariant.primary,
          onPress: () {
            HapticFeedback.mediumImpact();
            Navigator.of(context).pop(true);
          },
          child: Text(confirmLabel),
        ),
        FButton(
          variant: FButtonVariant.ghost,
          onPress: () => Navigator.of(context).pop(false),
          child: const Text(S.cancel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Prompts for the Owner password (`confirm_password` on sensitive writes).
Future<String?> showPasswordConfirmDialog(
  BuildContext context, {
  String title = S.confirmPasswordTitle,
  String body = S.confirmPasswordBody,
  String confirmLabel = S.confirm,
  String? error,
}) {
  return showFDialog<String>(
    context: context,
    builder: (context, style, animation) => _PasswordConfirm(
      style: style,
      animation: animation,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      error: error,
    ),
  );
}

class _PasswordConfirm extends StatefulWidget {
  const _PasswordConfirm({
    required this.style,
    required this.animation,
    required this.title,
    required this.body,
    required this.confirmLabel,
    this.error,
  });

  final FDialogStyle style;
  final Animation<double> animation;
  final String title;
  final String body;
  final String confirmLabel;
  final String? error;

  @override
  State<_PasswordConfirm> createState() => _PasswordConfirmState();
}

class _PasswordConfirmState extends State<_PasswordConfirm> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) {
      setState(() => _error = S.vRequired);
      return;
    }
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    style: widget.style,
    animation: widget.animation,
    title: widget.title,
    body: widget.body,
    content: FTextField.password(
      control: FTextFieldControl.managed(controller: _controller),
      label: const Text(S.confirmPasswordField),
      autofocus: true,
      error: _error == null ? null : Text(_error!),
      textInputAction: TextInputAction.done,
      onSubmit: (_) => _submit(),
    ),
    actions: [
      FButton(onPress: _submit, child: Text(widget.confirmLabel)),
      FButton(
        variant: FButtonVariant.ghost,
        onPress: () => Navigator.of(context).pop(),
        child: const Text(S.cancel),
      ),
    ],
  );
}

/// A ForUI button that shows a spinner and ignores taps while [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPress,
    this.loading = false,
    this.variant = FButtonVariant.primary,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPress;
  final bool loading;
  final FButtonVariant variant;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) => FButton(
    variant: variant,
    mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
    onPress: loading ? null : onPress,
    prefix: loading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: FCircularProgress(size: FCircularProgressSizeVariant.sm),
          )
        : (icon == null ? null : Icon(icon)),
    child: Text(label),
  );
}
