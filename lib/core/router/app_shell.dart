import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/fa.dart';
import '../theme/app_theme.dart';

/// Top-level navigation: bottom bar on phones, sidebar on tablets/desktop.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _items = [
    (FLucideIcons.layoutDashboard, S.navDashboard),
    (FLucideIcons.users, S.navStaff),
    (FLucideIcons.shield, S.navSecurity),
    (FLucideIcons.settings, S.navSettings),
    (FLucideIcons.ellipsis, S.navMore),
  ];

  void _go(int index) {
    if (index == shell.currentIndex) {
      // Re-selecting a tab pops it to its root, like iOS.
      shell.goBranch(index, initialLocation: true);
      return;
    }
    HapticFeedback.selectionClick();
    shell.goBranch(index);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= Insets.wideBreakpoint;
    if (wide) {
      return FScaffold(
        childPad: false,
        sidebar: FSidebar(
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Row(
              children: [
                const Icon(FLucideIcons.crown, color: AppColors.blue),
                const SizedBox(width: 10),
                Text(
                  S.appTagline,
                  style: context.theme.typography.body.md.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          children: [
            FSidebarGroup(
              children: [
                for (var i = 0; i < _items.length; i++)
                  FSidebarItem(
                    icon: Icon(_items[i].$1),
                    label: Text(_items[i].$2),
                    selected: shell.currentIndex == i,
                    onPress: () => _go(i),
                  ),
              ],
            ),
          ],
        ),
        child: shell,
      );
    }
    return FScaffold(
      childPad: false,
      footer: FBottomNavigationBar(
        index: shell.currentIndex,
        safeAreaBottom: true,
        onChange: _go,
        children: [
          for (final (icon, label) in _items)
            FBottomNavigationBarItem(icon: Icon(icon), label: Text(label)),
        ],
      ),
      child: shell,
    );
  }
}
