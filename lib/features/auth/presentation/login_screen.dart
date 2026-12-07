import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_theme.dart';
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
    final t = context.theme;
    final auth = ref.watch(authControllerProvider);
    final notice = auth is AuthSignedOut ? auth.message : null;
    return FScaffold(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Logo(),
                    const SizedBox(height: 24),
                    Text(
                      S.loginTitle,
                      textAlign: TextAlign.center,
                      style: t.typography.body.xl2.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      S.loginSubtitle,
                      textAlign: TextAlign.center,
                      style: t.typography.body.sm.copyWith(
                        color: t.colors.mutedForeground,
                        height: 1.7,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (_errors.general != null)
                      ErrorBanner(_errors.general!)
                    else if (notice != null)
                      ErrorBanner(notice),
                    FTextField(
                      control: FTextFieldControl.managed(controller: _username),
                      label: const Text(S.username),
                      hint: S.usernameHint,
                      textDirection: TextDirection.ltr,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      error: _errors['username'] == null
                          ? null
                          : Text(_errors['username']!),
                    ),
                    const SizedBox(height: 14),
                    FTextField.password(
                      control: FTextFieldControl.managed(controller: _password),
                      label: const Text(S.password),
                      textInputAction: TextInputAction.done,
                      onSubmit: (_) => _submit(),
                      error: _errors['password'] == null
                          ? null
                          : Text(_errors['password']!),
                    ),
                    const SizedBox(height: 22),
                    LoadingButton(
                      label: _busy ? S.loggingIn : S.login,
                      loading: _busy,
                      onPress: _submit,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      S.noRecoveryNote,
                      textAlign: TextAlign.center,
                      style: t.typography.body.xs2.copyWith(
                        color: t.colors.mutedForeground,
                        height: 1.8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppConfig.normalizedBaseUrl,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: t.typography.body.xs3.copyWith(
                        color: t.colors.mutedForeground.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3D9BFF), AppColors.blue, Color(0xFF0050C8)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(FLucideIcons.crown, size: 36, color: Color(0xFFFFFFFF)),
    ),
  );
}

/// Shown while restoring the stored session, or when that failed offline.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    return FScaffold(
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
                  FButton(
                    variant: FButtonVariant.ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () =>
                        ref.read(authControllerProvider.notifier).logout(),
                    child: const Text(S.logout),
                  ),
                ],
              )
            : const Column(
                mainAxisSize: MainAxisSize.min,
                children: [_Logo(), SizedBox(height: 28), FCircularProgress()],
              ),
      ),
    );
  }
}
