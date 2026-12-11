import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/state_views.dart';
import '../data/dashboard.dart';

/// Owner dashboard — `GET /owner/dashboard`.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dashboardProvider);
    return AppPage(
      title: S.dashboardTitle,
      maxWidth: 1100,
      actions: [
        HeaderAction(
          icon: AppIcons.refresh,
          semanticsLabel: S.refresh,
          onPress: () => ref.invalidate(dashboardProvider),
        ),
      ],
      onRefresh: () => ref.refresh(dashboardProvider.future),
      child: AsyncBody(
        value: value,
        onRetry: () => ref.invalidate(dashboardProvider),
        data: (d) => _DashboardBody(d),
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody(this.d);
  final OwnerDashboard d;

  @override
  Widget build(BuildContext context) {
    final n = PersianFormat.number;
    final money = PersianFormat.toman;

    final users = [
      const SectionTitle(S.dashUsers),
      _Hero(
        label: S.dashUsersTotal,
        value: n(d.usersTotal),
        icon: AppIcons.users,
        trailingLabel: S.dashUsersNew7,
        trailingValue: n(d.usersNew7Days),
      ),
      if (d.usersByStatus.isNotEmpty) ...[
        const Gap(10),
        _Breakdown(entries: d.usersByStatus, label: Labels.userStatus),
      ],
      const Gap(Insets.section),
    ];

    final wallet = [
      const SectionTitle(S.dashWallet),
      ResponsiveGrid(
        minTileWidth: 200,
        maxColumns: 2,
        children: [
          StatCard(
            label: S.dashAvailable,
            value: money(d.walletAvailable),
            icon: AppIcons.wallet,
            color: AppColors.green,
          ),
          StatCard(
            label: S.dashReserved,
            value: money(d.walletReserved),
            icon: AppIcons.lock,
            color: AppColors.orange,
          ),
        ],
      ),
      const Gap(Insets.section),
    ];

    final money1 = [
      const SectionTitle(S.dashDeposits),
      ResponsiveGrid(
        minTileWidth: 150,
        maxColumns: 3,
        children: [
          StatCard(
            label: S.dashPendingCount,
            value: n(d.depositsPendingCount),
            icon: AppIcons.clock,
            color: AppColors.orange,
          ),
          StatCard(
            label: S.dashPendingAmount,
            value: money(d.depositsPendingAmount),
            icon: AppIcons.wallet,
          ),
          StatCard(
            label: S.dashApproved30,
            value: money(d.depositsApproved30Days),
            icon: AppIcons.success,
            color: AppColors.green,
          ),
        ],
      ),
      const Gap(Insets.section),
      const SectionTitle(S.dashWithdrawals),
      ResponsiveGrid(
        minTileWidth: 150,
        maxColumns: 2,
        children: [
          StatCard(
            label: S.dashOpenCount,
            value: n(d.withdrawalsOpenCount),
            icon: AppIcons.ordered,
            color: AppColors.orange,
          ),
          StatCard(
            label: S.dashOpenAmount,
            value: money(d.withdrawalsOpenAmount),
            icon: AppIcons.wallet,
            color: AppColors.indigo,
          ),
        ],
      ),
      const Gap(Insets.section),
    ];

    final ops = [
      const SectionTitle(S.dashRooms),
      if (d.roomsByStatus.isEmpty)
        const _Muted(S.dashNoData)
      else
        _Breakdown(entries: d.roomsByStatus, label: Labels.roomStatus),
      const Gap(Insets.section),
      const SectionTitle(S.dashTickets),
      ResponsiveGrid(
        minTileWidth: 150,
        maxColumns: 2,
        children: [
          StatCard(
            label: S.dashTicketsPending,
            value: n(d.ticketsPending),
            icon: AppIcons.ticket,
            color: AppColors.orange,
          ),
          StatCard(
            label: S.dashTicketsOpen,
            value: n(d.ticketsOpen),
            icon: AppIcons.ticket,
            color: AppColors.teal,
          ),
        ],
      ),
      const Gap(Insets.section),
    ];

    final security = [
      const SectionTitle(S.dashSecurity),
      ResponsiveGrid(
        minTileWidth: 150,
        maxColumns: 4,
        children: [
          StatCard(
            label: S.dashActiveBlocks,
            value: n(d.activeIpBlocks),
            icon: AppIcons.ipBlock,
            color: AppColors.red,
          ),
          for (final sev in const ['info', 'warning', 'critical'])
            StatCard(
              label: Labels.severity(sev),
              caption: S.dashEvents24,
              value: n(d.securityEvents24h[sev] ?? 0),
              icon: AppIcons.shieldAlert,
              color: switch (sev) {
                'critical' => AppColors.red,
                'warning' => AppColors.orange,
                _ => AppColors.teal,
              },
            ),
        ],
      ),
      const Gap(Insets.section),
      AppSection(
        label: const Text(S.dashRecentCritical),
        children: d.recentCritical.isEmpty
            ? [
                const AppTile(
                  prefix: Icon(AppIcons.shieldCheck, color: AppColors.green),
                  title: Text(S.dashNoCritical),
                ),
              ]
            : [
                for (final e in d.recentCritical)
                  AppTile(
                    prefix: const Icon(AppIcons.warning, color: AppColors.red),
                    title: Text(e.type, textDirection: TextDirection.ltr),
                    subtitle: Text(PersianFormat.dateTime(e.at)),
                    details: e.ip == null
                        ? null
                        : Text(e.ip!, textDirection: TextDirection.ltr),
                  ),
              ],
      ),
    ];

    final revenue = [
      AppSection(
        label: const Text(S.dashRevenue),
        children: [
          AppTile(
            prefix: const IconBadge(
              icon: AppIcons.chart,
              color: AppColors.green,
            ),
            title: const Text(S.dashRevenueNet),
            details: Text(
              money(d.revenueNet),
              style: const TextStyle(
                color: AppColors.label,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          infoTile(
            context,
            label: S.dashFeesCollected,
            value: money(d.feesCollected),
          ),
          infoTile(
            context,
            label: S.dashFeesReversed,
            value: money(d.feesReversed),
          ),
          infoTile(
            context,
            label: S.dashRemainders,
            value: money(d.settlementRemainders),
          ),
        ],
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TwoColumn(
          breakpoint: 820,
          start: [...users, ...wallet, ...money1],
          end: [...ops, ...revenue, ...security],
        ),
        Center(
          child: Text(
            '${S.dashGeneratedAt}: ${PersianFormat.dateTime(d.generatedAt)}',
            style: AppText.caption,
          ),
        ),
      ],
    );
  }
}

/// Big headline figure (total users) with a secondary figure beside it.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.label,
    required this.value,
    required this.icon,
    required this.trailingLabel,
    required this.trailingValue,
  });

  final String label;
  final String value;
  final IconData icon;
  final String trailingLabel;
  final String trailingValue;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(Insets.cardRadius + 4),
      gradient: const LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [Color(0xFF1A3A6B), Color(0xFF14213D), AppColors.cell],
        stops: [0, 0.55, 1],
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: AppColors.teal),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppText.footnote.copyWith(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  style: AppText.largeTitle.copyWith(fontSize: 36),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.green.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+$trailingValue',
                style: AppText.title3.copyWith(color: AppColors.green),
              ),
              Text(
                trailingLabel,
                style: AppText.caption.copyWith(color: AppColors.green),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Text(
      text,
      style: AppText.subheadline.copyWith(color: AppColors.secondaryLabel),
    ),
  );
}

/// Count-per-status breakdown: a stacked bar plus a legend.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.entries, required this.label});

  final Map<String, int> entries;
  final String Function(String) label;

  static const _palette = [
    AppColors.blue,
    AppColors.green,
    AppColors.orange,
    AppColors.purple,
    AppColors.red,
    AppColors.teal,
    AppColors.yellow,
    AppColors.pink,
  ];

  @override
  Widget build(BuildContext context) {
    final total = entries.values.fold<int>(0, (a, b) => a + b);
    final sorted = entries.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? const ColoredBox(color: AppColors.fillTertiary)
                  : Row(
                      children: [
                        for (var i = 0; i < sorted.length; i++)
                          if (sorted[i].value > 0)
                            Expanded(
                              flex: (sorted[i].value * 1000 ~/ total).clamp(
                                1,
                                1000,
                              ),
                              child: Container(
                                margin: EdgeInsetsDirectional.only(
                                  end: i == sorted.length - 1 ? 0 : 2,
                                ),
                                color: _palette[i % _palette.length],
                              ),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < sorted.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _palette[i % _palette.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      label(sorted[i].key),
                      style: AppText.subheadline,
                    ),
                  ),
                  if (total > 0)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Text(
                        '٪${PersianFormat.number((sorted[i].value * 100 / total).round())}',
                        style: AppText.footnote,
                      ),
                    ),
                  Text(
                    PersianFormat.number(sorted[i].value),
                    style: AppText.subheadline.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
