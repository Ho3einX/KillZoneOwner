import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api/json.dart';
import '../format/persian_format.dart';
import '../l10n/fa.dart';
import '../theme/app_theme.dart';
import 'app_page.dart';

/// Tone of a [StatusPill].
enum Tone { success, warning, danger, info, neutral }

/// Rounded coloured status label (iOS-style tinted pill).
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      Tone.success => (AppColors.green, AppColors.greenSoft),
      Tone.warning => (AppColors.orange, AppColors.orangeSoft),
      Tone.danger => (AppColors.red, AppColors.redSoft),
      Tone.info => (AppColors.blue, AppColors.blueSoft),
      Tone.neutral => (
        context.theme.colors.mutedForeground,
        context.theme.colors.secondary,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: context.theme.typography.body.xs2.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

/// Read-only label/value tile for detail screens.
FTile infoTile(
  BuildContext context, {
  required String label,
  required String value,
  IconData? icon,
  bool ltrValue = false,
}) => FTile(
  prefix: icon == null ? null : Icon(icon),
  title: Text(label),
  details: Text(
    value,
    textDirection: ltrValue ? TextDirection.ltr : null,
    overflow: TextOverflow.ellipsis,
  ),
);

/// Navigable tile with a directional chevron.
FTile navTile(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
  Color? iconColor,
  Widget? details,
  required VoidCallback onPress,
}) => FTile(
  prefix: icon == null ? null : _IconBadge(icon: icon, color: iconColor),
  title: Text(title),
  subtitle: subtitle == null ? null : Text(subtitle),
  details: details,
  suffix: Icon(forwardIcon(context)),
  onPress: () {
    HapticFeedback.selectionClick();
    onPress();
  },
);

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, this.color});
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.blue;
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 17, color: const Color(0xFFFFFFFF)),
    );
  }
}

/// Previous / next pager for paginated lists.
class PagerBar extends StatelessWidget {
  const PagerBar({super.key, required this.pagination, required this.onPage});

  final Pagination? pagination;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final p = pagination;
    if (p == null || p.totalPages <= 1) {
      return p == null
          ? const SizedBox.shrink()
          : _caption(
              context,
              tr(S.totalItems, {'count': PersianFormat.number(p.total)}),
            );
    }
    return Padding(
      padding: const EdgeInsets.only(top: Insets.gap),
      child: Row(
        children: [
          FButton.icon(
            onPress: p.hasPrevious ? () => onPage(p.page - 1) : null,
            child: Icon(backIcon(context)),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  tr(S.pageOf, {
                    'page': PersianFormat.number(p.page),
                    'total': PersianFormat.number(p.totalPages),
                  }),
                  style: context.theme.typography.body.sm,
                ),
                const SizedBox(height: 2),
                Text(
                  tr(S.totalItems, {'count': PersianFormat.number(p.total)}),
                  style: context.theme.typography.body.xs2.copyWith(
                    color: context.theme.colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          FButton.icon(
            onPress: p.hasNext ? () => onPage(p.page + 1) : null,
            child: Icon(forwardIcon(context)),
          ),
        ],
      ),
    );
  }

  Widget _caption(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: Insets.gap),
    child: Center(
      child: Text(
        text,
        style: context.theme.typography.body.xs2.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
    ),
  );
}

/// Dashboard metric card.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.blue,
    this.caption,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return FCard(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.typography.body.xs.copyWith(
                      color: t.colors.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: t.typography.body.xl.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 4),
              Text(
                caption!,
                style: t.typography.body.xs2.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Responsive grid of equally sized children (2 columns on phones, 3–4 on
/// tablets).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 160,
  });

  final List<Widget> children;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / minTileWidth).floor().clamp(2, 4);
      const spacing = 10.0;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final c in children) SizedBox(width: width, child: c)],
      );
    },
  );
}

/// Text field bound to a controller with an optional (server) error.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.description,
    this.error,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.ltr = false,
    this.enabled = true,
    this.maxLines = 1,
    this.autofocus = false,
    this.onSubmit,
    this.onChange,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? description;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;

  /// Force left-to-right input (emails, IPs, identifiers).
  final bool ltr;
  final bool enabled;
  final int maxLines;
  final bool autofocus;
  final ValueChanged<String>? onSubmit;
  final ValueChanged<String>? onChange;

  @override
  Widget build(BuildContext context) => FTextField(
    control: FTextFieldControl.managed(
      controller: controller,
      onChange: onChange == null ? null : (v) => onChange!(v.text),
    ),
    label: Text(label),
    hint: hint,
    description: description == null ? null : Text(description!),
    error: error == null ? null : Text(error!),
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    textDirection: ltr ? TextDirection.ltr : null,
    textAlign: TextAlign.start,
    enabled: enabled,
    maxLines: maxLines,
    autofocus: autofocus,
    onSubmit: onSubmit,
  );
}
