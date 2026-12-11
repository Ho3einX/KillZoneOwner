import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/router/app_shell.dart' show AppLogo;
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/state_views.dart';
import '../application/auth_controller.dart';

/// Owner sign-in — `POST /admin/auth/login` (username + password, no OTP).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final local = <String, String>{
      if (_username.text.trim().isEmpty) 'username': S.vRequired,
      if (_password.text.isEmpty) 'password': S.vRequired,
    };
    if (local.isNotEmpty) {
      setState(() => _errors = FormErrors(fields: local));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _errors = FormErrors.empty;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(_username.text.trim(), _password.text);
      HapticFeedback.mediumImpact();
    } on NotOwnerException catch (e) {
      setState(() => _errors = FormErrors(general: e.message));
    } on ApiException catch (e) {
      HapticFeedback.heavyImpact();
      setState(
        () => _errors = FormErrors.from(
          e,
          knownFields: const {'username', 'password'},
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final notice = auth is AuthSignedOut ? auth.message : null;
    return AuthScaffold(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AppLogo()),
            const SizedBox(height: 22),
            Text(
              S.loginTitle,
              textAlign: TextAlign.center,
              style: AppText.title1,
            ),
            const SizedBox(height: 6),
            Text(
              S.loginSubtitle,
              textAlign: TextAlign.center,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabel,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 28),
            if (_errors.general != null)
              ErrorBanner(_errors.general!)
            else if (notice != null)
              ErrorBanner(notice),
            AppTextField(
              controller: _username,
              label: S.username,
              hint: S.usernameHint,
              ltr: true,
              autocorrect: false,
              prefixIcon: AppIcons.user,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              error: _errors['username'],
            ),
            const SizedBox(height: 14),
            AppTextField.password(
              controller: _password,
              label: S.password,
              textInputAction: TextInputAction.done,
              onSubmit: (_) => _submit(),
              error: _errors['password'],
            ),
            const SizedBox(height: 24),
            LoadingButton(
              label: _busy ? S.loggingIn : S.login,
              loading: _busy,
              onPress: _submit,
            ),
            const SizedBox(height: 22),
            Text(
              S.noRecoveryNote,
              textAlign: TextAlign.center,
              style: AppText.footnote.copyWith(height: 1.8),
            ),
            const SizedBox(height: 10),
            Text(
              AppConfig.normalizedBaseUrl,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: AppText.caption2.copyWith(color: AppColors.tertiaryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen layout for sign-in style pages: content centred vertically
/// when there is room, scrollable and lifted above the keyboard when not.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child, this.maxWidth = 400});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle,
      child: ColoredBox(
        color: AppColors.background,
        child: Padding(
          padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 40).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: child,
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

/// Shown while restoring the stored session, or when that failed offline.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: auth is AuthBootFailed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorView(
                    error: auth.error,
                    onRetry: () =>
                        ref.read(authControllerProvider.notifier).restore(),
                  ),
                  AppButton(
                    variant: AppButtonVariant.ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () =>
                        ref.read(authControllerProvider.notifier).logout(),
                    child: const Text(S.logout),
                  ),
                ],
              )
            : const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppLogo(),
                  SizedBox(height: 32),
                  Spinner(radius: 11),
                ],
              ),
      ),
    );
  }
}
