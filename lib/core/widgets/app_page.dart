import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/fa.dart';
import '../theme/app_theme.dart';

/// Directional "back" chevron: points right in RTL layouts.
IconData backIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? FLucideIcons.chevronRight
    : FLucideIcons.chevronLeft;

/// Directional "forward" chevron used on navigable tiles.
IconData forwardIcon(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
    ? FLucideIcons.chevronLeft
    : FLucideIcons.chevronRight;

/// Standard page: ForUI scaffold + header, centred max-width content,
/// optional pull-to-refresh.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.nested = false,
    this.onRefresh,
    this.scrollable = true,
    this.footer,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;

  /// Nested pages get a centred title and a back button.
  final bool nested;
  final Future<void> Function()? onRefresh;

  /// When false, [child] is laid out as-is (e.g. it is itself a list).
  final bool scrollable;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final header = nested
        ? FHeader.nested(
            title: Text(title),
            prefixes: [
              FHeaderAction(
                icon: Icon(backIcon(context)),
                semanticsLabel: S.back,
                onPress: () {
                  HapticFeedback.selectionClick();
                  if (context.canPop()) context.pop();
                },
              ),
            ],
            suffixes: actions,
          )
        : FHeader(title: Text(title), suffixes: actions);

    Widget body = scrollable
        ? ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              Insets.page,
              8,
              Insets.page,
              Insets.section * 2,
            ),
            children: [child],
          )
        : child;
    if (onRefresh != null) {
      body = RefreshIndicator(
        color: AppColors.blue,
        backgroundColor: context.theme.colors.card,
        onRefresh: onRefresh!,
        child: body,
      );
    }

    return FScaffold(
      header: header,
      footer: footer,
      childPad: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Insets.maxContentWidth),
          child: body,
        ),
      ),
    );
  }
}

/// Small uppercase-style section caption.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Padding(
      padding: const EdgeInsets.only(top: Insets.section, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Vertical spacing helper.
class Gap extends StatelessWidget {
  const Gap([this.size = Insets.gap, Key? key]) : super(key: key);
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}
