import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_exception.dart';
import '../format/persian_format.dart';
import '../l10n/fa.dart';
import '../theme/app_theme.dart';

/// Centred loading indicator.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 64),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FCircularProgress(),
        const SizedBox(height: 16),
        Text(
          label ?? S.loading,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
          ),
        ),
      ],
    ),
  );
}

/// Large icon + title + message, used by empty and error states.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final color = iconColor ?? t.colors.mutedForeground;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: color),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.typography.body.md.copyWith(fontWeight: FontWeight.w700),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
                height: 1.7,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Empty list / no data state.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.title = S.emptyTitle,
    this.message,
    this.icon = FLucideIcons.inbox,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      MessageView(icon: icon, title: title, message: message, action: action);
}

/// Error state with the server's Persian message and a retry button.
///
/// `403 owner_only` / other 403s render a permission-denied view, and
/// `503 module_disabled` renders a module-disabled view.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error is ApiException
        ? error as ApiException
        : const ApiException(kind: ApiErrorKind.unknown, message: S.errUnknown);

    if (e.isForbidden && e.code != 'must_change_password') {
      return MessageView(
        icon: FLucideIcons.shieldBan,
        iconColor: AppColors.orange,
        title: S.permissionDeniedTitle,
        message: e.isOwnerOnly ? S.permissionDeniedBody : e.message,
      );
    }
    if (e.isModuleDisabled) {
      return MessageView(
        icon: FLucideIcons.toggleLeft,
        iconColor: AppColors.orange,
        title: S.moduleDisabledTitle,
        message: e.message,
        action: _retry(),
      );
    }
    final icon = switch (e.kind) {
      ApiErrorKind.network => FLucideIcons.wifiOff,
      ApiErrorKind.timeout => FLucideIcons.clock,
      _ => FLucideIcons.circleAlert,
    };
    var message = e.message;
    if (e.retryAfter != null) {
      message =
          '$message\n${tr(S.errRetryAfter, {'seconds': PersianFormat.digits(e.retryAfter)})}';
    }
    return MessageView(
      icon: icon,
      iconColor: AppColors.red,
      title: S.errorTitle,
      message: message,
      action: _retry(),
    );
  }

  Widget? _retry() => onRetry == null
      ? null
      : FButton(
          variant: FButtonVariant.outline,
          mainAxisSize: MainAxisSize.min,
          onPress: onRetry,
          prefix: const Icon(FLucideIcons.refreshCw),
          child: const Text(S.retry),
        );
}

/// Renders an [AsyncValue] with consistent loading / error / data states.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.loading,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    final v = value;
    // Keep showing data while refreshing in the background.
    if (v.hasValue && !v.hasError) {
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: const ValueKey('data'),
          child: data(v.requireValue),
        ),
      );
    }
    if (v.hasError) {
      return ErrorView(error: v.error!, onRetry: onRetry);
    }
    return loading ?? const LoadingView();
  }
}

/// Inline destructive alert, used for form-level errors.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Insets.gap),
    child: FAlert(
      variant: FAlertVariant.destructive,
      icon: const Icon(FLucideIcons.circleAlert),
      title: Text(message),
    ),
  );
}

/// Informational alert.
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.message, {super.key, this.icon = FLucideIcons.info});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Insets.gap),
    child: FAlert(
      icon: Icon(icon),
      title: Text(message, style: const TextStyle(height: 1.7)),
    ),
  );
}
