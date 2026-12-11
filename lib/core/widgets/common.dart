import 'package:cupertino_ui/cupertino_ui.dart';

import '../api/json.dart';
import '../format/persian_format.dart';
import '../l10n/fa.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_page.dart';
import 'kit.dart';

export 'kit.dart';

/// Rounded tinted status label.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2.5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: tone == Tone.neutral ? 0.22 : 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.caption.copyWith(
          color: tone == Tone.neutral ? AppColors.secondaryLabel : c,
          fontWeight: FontWeight.w600,
          height: 1.45,
        ),
      ),
    );
  }
}

/// Read-only label/value row for detail screens.
AppTile infoTile(
  BuildContext context, {
  required String label,
  required String value,
  IconData? icon,
  bool ltrValue = false,
}) => AppTile(
  prefix: icon == null ? null : Icon(icon, color: AppColors.secondaryLabel),
  title: Text(label),
  details: Text(
    value,
    textDirection: ltrValue ? TextDirection.ltr : null,
    overflow: TextOverflow.ellipsis,
  ),
);

/// Navigable row with a coloured icon badge and a disclosure chevron.
AppTile navTile(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
  Color? iconColor,
  Widget? details,
  required VoidCallback onPress,
}) => AppTile(
  prefix: icon == null
      ? null
      : IconBadge(icon: icon, color: iconColor ?? AppColors.blue),
  title: Text(title),
  subtitle: subtitle == null
      ? null
      : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
  details: details,
  chevron: true,
  onPress: onPress,
);

/// Previous / next pager for paginated lists.
class PagerBar extends StatelessWidget {
  const PagerBar({super.key, required this.pagination, required this.onPage});

  final Pagination? pagination;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final p = pagination;
    if (p == null) return const SizedBox.shrink();
    final total = Text(
      tr(S.totalItems, {'count': PersianFormat.number(p.total)}),
      style: AppText.footnote,
      textAlign: TextAlign.center,
    );
    if (p.totalPages <= 1) {
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Center(child: total),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          AppIconButton(
            icon: backIcon(context),
            semanticsLabel: S.previous,
            onPress: p.hasPrevious ? () => onPage(p.page - 1) : null,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  tr(S.pageOf, {
                    'page': PersianFormat.number(p.page),
                    'total': PersianFormat.number(p.totalPages),
                  }),
                  style: AppText.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                total,
              ],
            ),
          ),
          AppIconButton(
            icon: forwardIcon(context),
            semanticsLabel: S.next,
            onPress: p.hasNext ? () => onPage(p.page + 1) : null,
          ),
        ],
      ),
    );
  }
}

/// Dashboard metric card (Health-app style: tinted glyph, caption, figure).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.color = AppColors.blue,
    this.caption,
    this.onPress,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color color;
  final String? caption;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => AppCard(
    onPress: onPress,
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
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
                style: AppText.footnote.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onPress != null)
              const Icon(
                AppIcons.forward,
                size: 13,
                color: AppColors.tertiaryLabel,
              ),
          ],
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: AppText.title2.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 3),
          Text(
            caption!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption,
          ),
        ],
      ],
    ),
  );
}

/// Responsive grid of equally sized children: columns follow the available
/// width (2 on phones, up to [maxColumns] on wide screens).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 160,
    this.maxColumns = 4,
    this.minColumns = 2,
    this.spacing = 10,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final int minColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / minTileWidth).floor().clamp(
        minColumns,
        maxColumns,
      );
      final width =
          (constraints.maxWidth - spacing * (columns - 1)) / columns - 0.01;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final c in children) SizedBox(width: width, child: c)],
      );
    },
  );
}

/// Lays [children] out in two columns on wide screens, one on phones.
class TwoColumn extends StatelessWidget {
  const TwoColumn({
    super.key,
    required this.start,
    required this.end,
    this.breakpoint = 860,
    this.gap = 20,
  });

  final List<Widget> start;
  final List<Widget> end;
  final double breakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < breakpoint) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...start, ...end],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: start,
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: end,
            ),
          ),
        ],
      );
    },
  );
}
