import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/json.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/form_errors.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/auth_controller.dart';
import '../data/settings_repository.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Connection tests — `POST /owner/smtp/test` and `POST /owner/push/test`.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppPage(
    title: S.toolsTitle,
    nested: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(S.smtpTest),
        SmtpTestCard(),
        SectionTitle(S.pushTest),
        PushTestCard(),
      ],
    ),
  );
}

/// Sends a test email with the current SMTP settings.
class SmtpTestCard extends ConsumerStatefulWidget {
  const SmtpTestCard({super.key});

  @override
  ConsumerState<SmtpTestCard> createState() => _SmtpTestCardState();
}

class _SmtpTestCardState extends ConsumerState<SmtpTestCard> {
  late final TextEditingController _email;
  bool _busy = false;
  FormErrors _errors = FormErrors.empty;
  String? _success;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    _email = TextEditingController(
      text: auth is AuthSignedIn ? (auth.account.email ?? '') : '',
    );
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!_emailRe.hasMatch(email)) {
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
      _success = null;
    });
    try {
      final msg = await ref.read(settingsRepositoryProvider).testSmtp(email);
      setState(() => _success = msg);
      if (mounted) Toasts.success(context, msg);
    } on ApiException catch (e) {
      setState(
        () => _errors = FormErrors.from(e, knownFields: const {'email'}),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          S.smtpTestBody,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
            height: 1.7,
          ),
        ),
        const Gap(12),
        if (_errors.general != null) ErrorBanner(_errors.general!),
        if (_success != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FAlert(
              icon: const Icon(
                FLucideIcons.circleCheck,
                color: AppColors.green,
              ),
              title: Text(_success!),
            ),
          ),
        AppTextField(
          controller: _email,
          label: S.smtpTestTo,
          keyboardType: TextInputType.emailAddress,
          ltr: true,
          error: _errors['email'],
          textInputAction: TextInputAction.done,
          onSubmit: (_) => _send(),
        ),
        const Gap(14),
        LoadingButton(
          label: S.smtpSend,
          icon: FLucideIcons.send,
          loading: _busy,
          onPress: _send,
        ),
      ],
    ),
  );
}

/// Validates the Firebase configuration.
class PushTestCard extends ConsumerStatefulWidget {
  const PushTestCard({super.key});

  @override
  ConsumerState<PushTestCard> createState() => _PushTestCardState();
}

class _PushTestCardState extends ConsumerState<PushTestCard> {
  bool _busy = false;
  PushTestResult? _result;
  ApiException? _error;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _result = null;
      _error = null;
    });
    try {
      final r = await ref.read(settingsRepositoryProvider).testPush();
      setState(() => _result = r);
    } on ApiException catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reason = _error == null ? null : J.map(_error!.data)['reason'];
    return FCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.pushTestBody,
            style: context.theme.typography.body.sm.copyWith(
              color: context.theme.colors.mutedForeground,
              height: 1.7,
            ),
          ),
          const Gap(12),
          if (_result != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FAlert(
                icon: const Icon(
                  FLucideIcons.circleCheck,
                  color: AppColors.green,
                ),
                title: Text(_result!.message),
                subtitle: _result!.projectId == null
                    ? null
                    : Text('${S.pushProject}: ${_result!.projectId}'),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FAlert(
                variant: FAlertVariant.destructive,
                icon: const Icon(FLucideIcons.circleAlert),
                title: Text(_error!.message),
                subtitle: reason == null
                    ? null
                    : Text(
                        '${S.pushFailReason}: ${Labels.pushReason('$reason')}',
                      ),
              ),
            ),
          LoadingButton(
            label: S.pushRun,
            icon: FLucideIcons.bell,
            loading: _busy,
            variant: FButtonVariant.outline,
            onPress: _run,
          ),
        ],
      ),
    );
  }
}
