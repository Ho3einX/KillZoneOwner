import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/persian_format.dart';
import '../../../core/l10n/fa.dart';
import '../../../core/l10n/labels.dart';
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
      actions: [
        FHeaderAction(
          icon: const Icon(FLucideIcons.refreshCw),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(S.dashUsers),
        ResponsiveGrid(
          children: [
            StatCard(
              label: S.dashUsersTotal,
              value: n(d.usersTotal),
              icon: FLucideIcons.users,
            ),
            StatCard(
              label: S.dashUsersNew7,
              value: n(d.usersNew7Days),
              icon: FLucideIcons.userPlus,
              color: AppColors.green,
            ),
          ],
        ),
        if (d.usersByStatus.isNotEmpty) ...[
          const Gap(10),
          _Breakdown(entries: d.usersByStatus, label: Labels.userStatus),
        ],
        const SectionTitle(S.dashWallet),
        ResponsiveGrid(
          minTileWidth: 220,
          children: [
            StatCard(
              label: S.dashAvailable,
              value: money(d.walletAvailable),
              icon: FLucideIcons.wallet,
            ),
            StatCard(
              label: S.dashReserved,
              value: money(d.walletReserved),
              icon: FLucideIcons.lock,
              color: AppColors.orange,
            ),
          ],
        ),
        const SectionTitle(S.dashDeposits),
        ResponsiveGrid(
          children: [
            StatCard(
              label: S.dashPendingCount,
              value: n(d.depositsPendingCount),
              icon: FLucideIcons.clock,
              color: AppColors.orange,
            ),
            StatCard(
              label: S.dashPendingAmount,
              value: money(d.depositsPendingAmount),
              icon: FLucideIcons.wallet,
            ),
            StatCard(
              label: S.dashApproved30,
              value: money(d.depositsApproved30Days),
              icon: FLucideIcons.circleCheck,
              color: AppColors.green,
            ),
          ],
        ),
        const SectionTitle(S.dashWithdrawals),
        ResponsiveGrid(
          children: [
            StatCard(
              label: S.dashOpenCount,
              value: n(d.withdrawalsOpenCount),
              icon: FLucideIcons.listOrdered,
              color: AppColors.orange,
            ),
            StatCard(
              label: S.dashOpenAmount,
              value: money(d.withdrawalsOpenAmount),
              icon: FLucideIcons.wallet,
            ),
          ],
        ),
        const SectionTitle(S.dashRooms),
        if (d.roomsByStatus.isEmpty)
          _muted(context, S.dashNoData)
        else
          _Breakdown(entries: d.roomsByStatus, label: Labels.roomStatus),
        const SectionTitle(S.dashTickets),
        ResponsiveGrid(
          children: [
            StatCard(
              label: S.dashTicketsPending,
              value: n(d.ticketsPending),
              icon: FLucideIcons.ticket,
              color: AppColors.orange,
            ),
            StatCard(
              label: S.dashTicketsOpen,
              value: n(d.ticketsOpen),
              icon: FLucideIcons.ticket,
            ),
          ],
        ),
        const SectionTitle(S.dashSecurity),
        ResponsiveGrid(
          children: [
            StatCard(
              label: S.dashActiveBlocks,
              value: n(d.activeIpBlocks),
              icon: FLucideIcons.shieldBan,
              color: AppColors.red,
            ),
            for (final sev in const ['info', 'warning', 'critical'])
              StatCard(
                label: Labels.severity(sev),
                caption: S.dashEvents24,
                value: n(d.securityEvents24h[sev] ?? 0),
                icon: FLucideIcons.shieldAlert,
                color: switch (sev) {
                  'critical' => AppColors.red,
                  'warning' => AppColors.orange,
                  _ => AppColors.teal,
                },
              ),
          ],
        ),
        const SectionTitle(S.dashRecentCritical),
        if (d.recentCritical.isEmpty)
          _muted(context, S.dashNoCritical)
        else
          FTileGroup(
            children: [
              for (final e in d.recentCritical)
                FTile(
                  prefix: const Icon(
                    FLucideIcons.triangleAlert,
                    color: AppColors.red,
                  ),
                  title: Text(e.type, textDirection: TextDirection.ltr),
                  subtitle: Text(PersianFormat.dateTime(e.at)),
                  details: e.ip == null
                      ? null
                      : Text(e.ip!, textDirection: TextDirection.ltr),
                ),
            ],
          ),
        const SectionTitle(S.dashRevenue),
        FTileGroup(
          children: [
            infoTile(
              context,
              label: S.dashRevenueNet,
              value: money(d.revenueNet),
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
        const Gap(16),
        Center(
          child: Text(
            '${S.dashGeneratedAt}: ${PersianFormat.dateTime(d.generatedAt)}',
            style: context.theme.typography.body.xs2.copyWith(
              color: context.theme.colors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }

  Widget _muted(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      text,
      style: context.theme.typography.body.sm.copyWith(
        color: context.theme.colors.mutedForeground,
      ),
    ),
  );
}

/// Count-per-status breakdown rendered as a tile group with bars.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.entries, required this.label});

  final Map<String, int> entries;
  final String Function(String) label;

  @override
  Widget build(BuildContext context) {
    final total = entries.values.fold<int>(0, (a, b) => a + b);
    final sorted = entries.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return FCard(
      child: Column(
        children: [
          for (final e in sorted)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label(e.key),
                          style: context.theme.typography.body.sm,
                        ),
                      ),
                      Text(
                        PersianFormat.number(e.value),
                        style: context.theme.typography.body.sm.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FDeterminateProgress(
                    value: total == 0 ? 0 : (e.value / total).clamp(0.0, 1.0),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
