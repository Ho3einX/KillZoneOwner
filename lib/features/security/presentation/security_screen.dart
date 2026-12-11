import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../core/l10n/fa.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/kit.dart';
import 'ip_blocks_view.dart';
import 'sessions_view.dart';

enum _SecurityTab { ipBlocks, sessions }

/// Security hub: IP blocklist and session management.
class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  _SecurityTab _tab = _SecurityTab.ipBlocks;

  @override
  Widget build(BuildContext context) => AppPage(
    title: S.navSecurity,
    refreshable: true,
    maxWidth: 900,
    actions: [
      if (_tab == _SecurityTab.ipBlocks)
        HeaderAction(
          icon: AppIcons.add,
          semanticsLabel: S.ipBlockCreate,
          onPress: () => showBlockIpSheet(context),
        ),
    ],
    bottom: AppSegmented<_SecurityTab>(
      value: _tab,
      segments: const {
        _SecurityTab.ipBlocks: S.ipBlocksTitle,
        _SecurityTab.sessions: S.sessionsTitle,
      },
      onChanged: (t) => setState(() => _tab = t),
    ),
    // Both tabs stay alive so filters and lookups survive switching.
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in _SecurityTab.values)
          Offstage(
            offstage: t != _tab,
            child: TickerMode(
              enabled: t == _tab,
              child: switch (t) {
                _SecurityTab.ipBlocks => const IpBlocksView(),
                _SecurityTab.sessions => const SessionsView(),
              },
            ),
          ),
      ],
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
    refreshable: true,
    maxWidth: 900,
    child: SessionsView(accountType: accountType, accountId: accountId),
  );
}
