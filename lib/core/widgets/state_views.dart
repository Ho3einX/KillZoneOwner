import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../format/persian_format.dart';
import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'kit.dart';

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
        const Spinner(radius: 12),
        const SizedBox(height: 14),
        Text(label ?? S.loading, style: AppText.footnote),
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
    final color = iconColor ?? AppColors.tertiaryLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 52, color: color),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: AppText.title3),
              if (message != null) ...[
                const SizedBox(height: 6),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabel,
                    height: 1.7,
                  ),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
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
    this.icon = AppIcons.empty,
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
        icon: AppIcons.forbidden,
        iconColor: AppColors.orange,
        title: S.permissionDeniedTitle,
        message: e.isOwnerOnly ? S.permissionDeniedBody : e.message,
      );
    }
    if (e.isModuleDisabled) {
      return MessageView(
        icon: AppIcons.moduleOff,
        iconColor: AppColors.orange,
        title: S.moduleDisabledTitle,
        message: e.message,
        action: _retry(),
      );
    }
    final icon = switch (e.kind) {
      ApiErrorKind.network => AppIcons.offline,
      ApiErrorKind.timeout => AppIcons.clock,
      _ => AppIcons.error,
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
      : AppButton(
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.medium,
          mainAxisSize: MainAxisSize.min,
          onPress: onRetry,
          prefix: const Icon(AppIcons.refresh),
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
    child: AppBanner(tone: Tone.danger, title: Text(message)),
  );
}

/// Informational alert.
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.message, {super.key, this.icon = AppIcons.info});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Insets.gap),
    child: AppBanner(
      tone: Tone.info,
      icon: icon,
      title: Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
    ),
  );
}
