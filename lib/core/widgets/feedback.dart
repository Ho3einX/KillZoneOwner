import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../api/api_exception.dart';
import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'kit.dart';

/// Toasts: a compact pill that drops in from the top, like iOS system HUDs
/// ("Copied", "Saved"). One at a time; a new toast replaces the current one.
abstract final class Toasts {
  static OverlayEntry? _entry;

  static void success(BuildContext context, String message) {
    HapticFeedback.lightImpact();
    _show(context, message, AppIcons.success, AppColors.green, 3);
  }

  static void error(BuildContext context, Object error) {
    HapticFeedback.heavyImpact();
    final message = error is ApiException ? error.message : S.errUnknown;
    _show(context, message, AppIcons.error, AppColors.red, 5);
  }

  static void _show(
    BuildContext context,
    String message,
    IconData icon,
    Color color,
    int seconds,
  ) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _dismiss();
    final entry = OverlayEntry(
      builder: (_) => _Toast(
        message: message,
        icon: icon,
        color: color,
        visibleFor: Duration(seconds: seconds),
        onDismiss: _dismiss,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  static void _dismiss() {
    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.icon,
    required this.color,
    required this.visibleFor,
    required this.onDismiss,
  });

  final String message;
  final IconData icon;
  final Color color;
  final Duration visibleFor;
  final VoidCallback onDismiss;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with TickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 220),
  )..forward();

  /// Drives the auto-dismiss with a ticker (not a Timer), so it stops with
  /// the widget.
  late final AnimationController _life;

  @override
  void initState() {
    super.initState();
    _life = AnimationController(vsync: this, duration: widget.visibleFor)
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _hide();
      })
      ..forward();
  }

  Future<void> _hide() async {
    if (!mounted) return;
    await _c.reverse();
    if (mounted) widget.onDismiss();
  }

  @override
  void dispose() {
    _life.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + 8;
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Positioned(
      top: top,
      left: 16,
      right: 16,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, -1.4),
              end: Offset.zero,
            ).animate(curve),
            child: FadeTransition(
              opacity: _c,
              child: GestureDetector(
                onTap: _hide,
                onVerticalDragEnd: (_) => _hide(),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 440),
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 11, 18, 11),
                  decoration: BoxDecoration(
                    color: const Color(0xF22C2C2E),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0x1FFFFFFF)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: widget.color, size: 22),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: AppText.subheadline.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.55,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS alert with a custom [content] area (e.g. a text field) and actions.
class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.title,
    this.body,
    this.content,
    required this.actions,
  });

  final String title;
  final String? body;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
    title: Text(title, style: AppText.headline),
    content: body == null && content == null
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (body != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    body!,
                    style: AppText.footnote.copyWith(
                      color: AppColors.label.withValues(alpha: 0.85),
                      height: 1.65,
                    ),
                  ),
                ),
              if (content != null) ...[
                const SizedBox(height: 12),
                _AlertContent(child: content!),
              ],
            ],
          ),
    actions: actions,
  );
}

/// Gives alert content a plain text style (alerts paint their own surface).
class _AlertContent extends StatelessWidget {
  const _AlertContent({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      DefaultTextStyle(style: AppText.body, child: child);
}

/// An alert button.
CupertinoDialogAction alertAction(
  BuildContext context,
  String label, {
  required VoidCallback? onPressed,
  bool destructive = false,
  bool isDefault = false,
}) => CupertinoDialogAction(
  onPressed: onPressed,
  isDestructiveAction: destructive,
  isDefaultAction: isDefault,
  textStyle: AppText.body.copyWith(
    color: destructive ? AppColors.red : AppColors.blue,
    fontWeight: isDefault ? FontWeight.w700 : FontWeight.w400,
  ),
  child: Text(label),
);

/// Asks the user to confirm an action. Resolves to true when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  String confirmLabel = S.confirm,
  bool destructive = false,
}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AppAlert(
      title: title,
      body: body,
      actions: [
        alertAction(
          context,
          S.cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        alertAction(
          context,
          confirmLabel,
          destructive: destructive,
          isDefault: !destructive,
          onPressed: () {
            HapticFeedback.mediumImpact();
            Navigator.of(context).pop(true);
          },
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
  return showCupertinoDialog<String>(
    context: context,
    builder: (context) => _PasswordConfirm(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      error: error,
    ),
  );
}

class _PasswordConfirm extends StatefulWidget {
  const _PasswordConfirm({
    required this.title,
    required this.body,
    required this.confirmLabel,
    this.error,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final String? error;

  @override
  State<_PasswordConfirm> createState() => _PasswordConfirmState();
}

class _PasswordConfirmState extends State<_PasswordConfirm> {
  final _controller = TextEditingController();
  late String? _error = widget.error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.isEmpty) {
      HapticFeedback.heavyImpact();
      setState(() => _error = S.vRequired);
      return;
    }
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) => AppAlert(
    title: widget.title,
    body: widget.body,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CupertinoTextField(
          controller: _controller,
          autofocus: true,
          obscureText: true,
          obscuringCharacter: '•',
          placeholder: S.confirmPasswordField,
          placeholderStyle: AppText.subheadline.copyWith(
            color: AppColors.tertiaryLabel,
          ),
          style: AppText.subheadline,
          textDirection: TextDirection.ltr,
          keyboardAppearance: Brightness.dark,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _submit(),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _error == null ? AppColors.opaqueSeparator : AppColors.red,
              width: 0.8,
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: AppColors.red),
            ),
          ),
      ],
    ),
    actions: [
      alertAction(
        context,
        S.cancel,
        onPressed: () => Navigator.of(context).pop(),
      ),
      alertAction(
        context,
        widget.confirmLabel,
        isDefault: true,
        onPressed: _submit,
      ),
    ],
  );
}

/// A full-width button that shows a spinner and ignores taps while
/// [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPress,
    this.loading = false,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPress;
  final bool loading;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) => AppButton(
    variant: variant,
    loading: loading,
    mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
    onPress: onPress,
    prefix: icon == null ? null : Icon(icon),
    child: Text(label),
  );
}

/// Asks for a short (optional) text in an alert. Resolves to the entered
/// text, or null when cancelled.
Future<String?> showTextPromptDialog(
  BuildContext context, {
  required String title,
  String? body,
  String? placeholder,
  required String confirmLabel,
  bool destructive = false,
}) {
  final controller = TextEditingController();
  return showCupertinoDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AppAlert(
      title: title,
      body: body,
      content: CupertinoTextField(
        controller: controller,
        autofocus: true,
        placeholder: placeholder,
        placeholderStyle: AppText.subheadline.copyWith(
          color: AppColors.tertiaryLabel,
        ),
        style: AppText.subheadline,
        keyboardAppearance: Brightness.dark,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.opaqueSeparator, width: 0.8),
        ),
      ),
      actions: [
        alertAction(
          context,
          S.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        alertAction(
          context,
          confirmLabel,
          destructive: destructive,
          isDefault: !destructive,
          onPressed: () => Navigator.of(context).pop(controller.text.trim()),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}
