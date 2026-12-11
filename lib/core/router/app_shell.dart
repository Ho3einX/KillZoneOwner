import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/kit.dart';

/// Top-level navigation: an iOS tab bar on phones and tablets, an
/// iPadOS-style sidebar on wide screens.
///
/// The shell never resizes for the keyboard (each page does that once) and
/// hides the tab bar while the keyboard is up, so pages are not squeezed
/// twice and no bar floats above the keyboard.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const items = [
    (AppIcons.dashboard, S.navDashboard, AppColors.blue),
    (AppIcons.staff, S.navStaff, AppColors.indigo),
    (AppIcons.security, S.navSecurity, AppColors.green),
    (AppIcons.settings, S.navSettings, AppColors.gray),
    (AppIcons.more, S.navMore, AppColors.orange),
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
    final mq = MediaQuery.of(context);
    if (mq.size.width >= Insets.wideBreakpoint) {
      return ColoredBox(
        color: AppColors.background,
        child: Row(
          children: [
            _Sidebar(index: shell.currentIndex, onSelect: _go),
            Container(width: 0.5, color: AppColors.separator),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeLeft: true,
                removeRight: true,
                child: shell,
              ),
            ),
          ],
        ),
      );
    }

    final keyboard = mq.viewInsets.bottom > 0;
    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          Expanded(
            child: keyboard
                ? shell
                // The tab bar takes the bottom safe area.
                : MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: shell,
                  ),
          ),
          if (!keyboard) _TabBar(index: shell.currentIndex, onSelect: _go),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.bar,
            border: Border(
              top: BorderSide(color: AppColors.separator, width: 0.5),
            ),
          ),
          padding: EdgeInsets.only(bottom: bottom > 0 ? bottom - 6 : 4),
          child: SizedBox(
            height: 54,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Row(
                  children: [
                    for (var i = 0; i < AppShell.items.length; i++)
                      Expanded(
                        child: _TabItem(
                          icon: AppShell.items[i].$1,
                          label: AppShell.items[i].$2,
                          selected: i == index,
                          onPress: () => onSelect(i),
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

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPress,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.blue : const Color(0xFF8E8E93);
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPress,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: selected ? 1.08 : 1,
              child: Icon(icon, size: 25, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption2.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Container(
      width: 272,
      color: AppColors.sidebar,
      padding: EdgeInsets.only(
        top: mq.padding.top + 18,
        bottom: mq.padding.bottom + 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: Row(
              children: [
                const AppLogo(size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.appName, style: AppText.title3),
                      Text(S.appTagline, style: AppText.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < AppShell.items.length; i++)
            _SidebarItem(
              icon: AppShell.items[i].$1,
              label: AppShell.items[i].$2,
              color: AppShell.items[i].$3,
              selected: i == index,
              onPress: () => onSelect(i),
            ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.selected,
    required this.onPress,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    child: Pressable(
      onPress: onPress,
      pressedOpacity: 0.7,
      semanticsLabel: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.blue : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 21, color: selected ? AppColors.label : color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppText.body.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The app mark: a gradient squircle with the crosshair glyph.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 76});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.27),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF4FA3FF), AppColors.blue, Color(0xFF3634C9)],
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.blue.withValues(alpha: 0.35),
          blurRadius: size * 0.3,
          offset: Offset(0, size * 0.12),
        ),
      ],
    ),
    child: Icon(AppIcons.logo, size: size * 0.52, color: AppColors.label),
  );
}
