import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'kit.dart';

/// Directional "back" chevron: points right in RTL layouts.
IconData backIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? AppIcons.chevronRight
    : AppIcons.chevronLeft;

/// Directional "forward" chevron used on navigable rows.
IconData forwardIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? AppIcons.chevronLeft
    : AppIcons.chevronRight;

/// iOS back button ("‹ Back"), drawn with the app's own glyph font.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    onPress: onPressed,
    semanticsLabel: S.back,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.back, size: 26, color: AppColors.blue),
          const SizedBox(width: 2),
          Text(S.back, style: AppText.body.copyWith(color: AppColors.blue)),
        ],
      ),
    ),
  );
}

/// Navigation-bar action: an icon (or short text) in the bar's tint colour.
class HeaderAction extends StatelessWidget {
  const HeaderAction({
    super.key,
    this.icon,
    this.label,
    required this.onPress,
    this.semanticsLabel,
    this.bold = false,
    this.loading = false,
  }) : assert(icon != null || label != null);

  final IconData? icon;
  final String? label;
  final VoidCallback? onPress;
  final String? semanticsLabel;

  /// Bold text, for the confirming action ("Save", "Done").
  final bool bold;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Spinner(radius: 9),
      );
    }
    final enabled = onPress != null;
    final color = enabled ? AppColors.blue : AppColors.tertiaryLabel;
    return Pressable(
      onPress: onPress == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onPress!();
            },
      semanticsLabel: semanticsLabel ?? label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: icon != null
                ? Icon(icon, size: 23, color: color)
                : Text(
                    label!,
                    style: AppText.body.copyWith(
                      color: color,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Lets content deep inside a page (e.g. the active tab of a segmented
/// page) own what the page's pull-to-refresh does. The page must set
/// [AppPage.refreshable].
class PageRefresher extends StatefulWidget {
  const PageRefresher({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<PageRefresher> createState() => _PageRefresherState();
}

class _PageRefresherState extends State<PageRefresher> {
  _RefreshRegistry? _registry;

  /// Only a visible (ticking) refresher answers the page's pull.
  bool active = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    active = TickerMode.valuesOf(context).enabled;
    final registry = context
        .dependOnInheritedWidgetOfExactType<_RefreshScope>()
        ?.registry;
    if (registry != _registry) {
      _registry?.remove(this);
      _registry = registry?..add(this);
    }
  }

  Future<void> refresh() => widget.onRefresh();

  @override
  void dispose() {
    _registry?.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _RefreshRegistry {
  final List<_PageRefresherState> _all = [];

  void add(_PageRefresherState s) => _all.add(s);
  void remove(_PageRefresherState s) => _all.remove(s);

  Future<void> Function()? get current {
    for (final s in _all.reversed) {
      if (s.mounted && s.active) return s.refresh;
    }
    return null;
  }
}

class _RefreshScope extends InheritedWidget {
  const _RefreshScope({required this.registry, required super.child});

  final _RefreshRegistry registry;

  @override
  bool updateShouldNotify(_RefreshScope old) => old.registry != registry;
}

/// Standard page: translucent iOS navigation bar with a large title that
/// collapses on scroll, pull-to-refresh, centred max-width content and a
/// keyboard-aware bottom.
///
/// Keyboard handling lives here and only here: the page shrinks by the
/// keyboard height once (the shell neither resizes nor shows its tab bar
/// while the keyboard is up), scroll views dismiss the keyboard on drag, and
/// a focused field is scrolled into view.
class AppPage extends StatefulWidget {
  const AppPage({
    super.key,
    required this.title,
    this.child,
    this.slivers,
    this.actions = const [],
    this.leading,
    this.nested = false,
    this.onRefresh,
    this.footer,
    this.bottom,
    this.maxWidth = Insets.maxContentWidth,
    this.largeTitle = true,
    this.padding,
    this.refreshable = false,
  }) : assert(child != null || slivers != null);

  final String title;

  /// Page content (laid out in a padded, centred column).
  final Widget? child;

  /// Alternatively, raw slivers (for long lazy lists).
  final List<Widget>? slivers;

  /// Trailing navigation-bar actions ([HeaderAction]s).
  final List<Widget> actions;

  /// Replaces the back button (e.g. a "Cancel" text action).
  final Widget? leading;

  /// Nested pages get a back button.
  final bool nested;
  final Future<void> Function()? onRefresh;

  /// Sticky bottom bar (primary action), kept above the keyboard.
  final Widget? footer;

  /// Pinned control under the title (e.g. a segmented control).
  final Widget? bottom;
  final double maxWidth;

  /// Large collapsing title; false gives a compact inline title.
  final bool largeTitle;
  final EdgeInsets? padding;

  /// Offer pull-to-refresh driven by a [PageRefresher] in the content.
  final bool refreshable;

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  final _registry = _RefreshRegistry();

  Future<void> _refresh() async {
    final fn = _registry.current ?? widget.onRefresh;
    if (fn != null) {
      HapticFeedback.mediumImpact();
      await fn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final margin = context.pageMargin;
    final canPop = w.nested && (ModalRoute.of(context)?.canPop ?? false);

    final leading =
        w.leading ??
        (canPop
            ? _BackButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  if (context.canPop()) context.pop();
                },
              )
            : null);
    final trailing = w.actions.isEmpty
        ? null
        : Row(mainAxisSize: MainAxisSize.min, children: w.actions);

    final bottom = w.bottom == null
        ? null
        : _BarBottom(
            child: Padding(
              padding: EdgeInsets.fromLTRB(margin, 2, margin, 10),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: w.maxWidth),
                  child: w.bottom,
                ),
              ),
            ),
          );

    final navBar = w.largeTitle
        ? CupertinoSliverNavigationBar(
            largeTitle: Text(
              w.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            middle: Text(w.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            alwaysShowMiddle: false,
            automaticallyImplyLeading: false,
            automaticallyImplyTitle: false,
            leading: leading,
            trailing: trailing,
            backgroundColor: AppColors.bar,
            border: const Border(
              bottom: BorderSide(color: AppColors.separator, width: 0.0),
            ),
            transitionBetweenRoutes: false,
            bottom: bottom,
            bottomMode: bottom == null ? null : NavigationBarBottomMode.always,
            padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
          )
        : SliverPersistentHeader(
            pinned: true,
            delegate: _CompactBar(
              title: w.title,
              leading: leading,
              trailing: trailing,
              bottom: bottom,
              topPadding: mq.padding.top,
            ),
          );

    final pagePad =
        w.padding ??
        EdgeInsets.fromLTRB(
          margin,
          8,
          margin,
          (w.footer == null ? mq.padding.bottom : 0) + Insets.section * 2,
        );

    final scroll = CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        // Cupertino collapses large titles in landscape (a phone idiom);
        // tablets and desktops keep them, as iPadOS does.
        if (context.isCompact || !w.largeTitle)
          navBar
        else
          MediaQuery(
            data: mq.copyWith(size: Size(mq.size.width, mq.size.width + 1)),
            child: navBar,
          ),
        if (w.onRefresh != null || w.refreshable)
          CupertinoSliverRefreshControl(onRefresh: _refresh),
        if (w.child != null)
          SliverPadding(
            padding: pagePad,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: w.maxWidth),
                  child: w.child,
                ),
              ),
            ),
          ),
        ...?w.slivers,
        if (w.slivers != null)
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: (w.footer == null ? mq.padding.bottom : 0) + 32,
            ),
          ),
      ],
    );

    Widget body = scroll;
    if (w.footer != null) {
      body = Column(
        children: [
          Expanded(child: scroll),
          _Footer(
            margin: margin,
            maxWidth: w.maxWidth,
            safeBottom: keyboard > 0 ? 0 : mq.padding.bottom,
            child: w.footer!,
          ),
        ],
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle,
      child: _RefreshScope(
        registry: _registry,
        child: ColoredBox(
          color: AppColors.background,
          child: Padding(
            // The one place the keyboard height is taken out of the layout.
            padding: EdgeInsets.only(bottom: keyboard),
            child: MediaQuery.removeViewInsets(
              context: context,
              removeBottom: true,
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactBar extends SliverPersistentHeaderDelegate {
  _CompactBar({
    required this.title,
    required this.leading,
    required this.trailing,
    required this.bottom,
    required this.topPadding,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final PreferredSizeWidget? bottom;
  final double topPadding;

  double get _height => topPadding + 44 + (bottom?.preferredSize.height ?? 0);

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.bar,
              border: overlaps || shrinkOffset > 0
                  ? const Border(
                      bottom: BorderSide(
                        color: AppColors.separator,
                        width: 0.5,
                      ),
                    )
                  : null,
            ),
            padding: EdgeInsets.only(top: topPadding),
            child: Column(
              children: [
                SizedBox(
                  height: 44,
                  child: NavigationToolbar(
                    leading: leading,
                    middle: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline,
                    ),
                    trailing: trailing,
                    middleSpacing: 8,
                  ),
                ),
                ?bottom,
              ],
            ),
          ),
        ),
      );

  @override
  bool shouldRebuild(_CompactBar old) =>
      old.title != title ||
      old.leading != leading ||
      old.trailing != trailing ||
      old.bottom != bottom ||
      old.topPadding != topPadding;
}

class _BarBottom extends StatelessWidget implements PreferredSizeWidget {
  const _BarBottom({required this.child});

  final Widget child;

  @override
  Size get preferredSize => const Size.fromHeight(46);

  @override
  Widget build(BuildContext context) => child;
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.child,
    required this.margin,
    required this.maxWidth,
    required this.safeBottom,
  });

  final Widget child;
  final double margin;
  final double maxWidth;
  final double safeBottom;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.bar,
      border: Border(top: BorderSide(color: AppColors.separator, width: 0.5)),
    ),
    padding: EdgeInsets.fromLTRB(margin, 10, margin, 10 + safeBottom),
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}

/// Section caption above a block of content.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.top = 4});

  final String text;
  final Widget? trailing;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(4, top, 4, 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            text,
            style: AppText.title3.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Spacing helper.
class Gap extends StatelessWidget {
  const Gap([this.size = Insets.gap, Key? key]) : super(key: key);
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}
