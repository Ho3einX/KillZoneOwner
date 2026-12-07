import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import 'ip_blocks_view.dart';
import 'sessions_view.dart';

/// Security hub: IP blocklist and session management.
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => AppPage(
    title: S.navSecurity,
    scrollable: false,
    actions: [
      if (_tab == 0)
        FHeaderAction(
          icon: const Icon(FLucideIcons.plus),
          semanticsLabel: S.ipBlockCreate,
          onPress: () => showBlockIpSheet(context),
        ),
    ],
    child: Padding(
      padding: const EdgeInsets.fromLTRB(Insets.page, 8, Insets.page, 0),
      child: FTabs(
        expands: true,
        control: FTabControl.lifted(
          index: _tab,
          onChange: (i) {
            HapticFeedback.selectionClick();
            setState(() => _tab = i);
          },
        ),
        children: const [
          FTabEntry(label: Text(S.ipBlocksTitle), child: IpBlocksView()),
          FTabEntry(label: Text(S.sessionsTitle), child: SessionsView()),
        ],
      ),
    ),
  );
}

/// Standalone sessions page (opened from an admin's detail screen).
class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key, this.accountType, this.accountId});

  final String? accountType;
  final String? accountId;

  @override
  Widget build(BuildContext context) => AppPage(
    title: S.sessionsTitle,
    nested: true,
    scrollable: false,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.page),
      child: SessionsView(accountType: accountType, accountId: accountId),
    ),
  );
}
