import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';

/// `data` of `GET /owner/dashboard`.
class OwnerDashboard {
  const OwnerDashboard({
    required this.usersTotal,
    required this.usersByStatus,
    required this.usersNew7Days,
    required this.roomsByStatus,
    required this.walletAvailable,
    required this.walletReserved,
    required this.depositsPendingCount,
    required this.depositsPendingAmount,
    required this.depositsApproved30Days,
    required this.withdrawalsOpenCount,
    required this.withdrawalsOpenAmount,
    required this.ticketsPending,
    required this.ticketsOpen,
    required this.securityEvents24h,
    required this.activeIpBlocks,
    required this.recentCritical,
    required this.revenueNet,
    required this.feesCollected,
    required this.feesReversed,
    required this.settlementRemainders,
    required this.generatedAt,
  });

  factory OwnerDashboard.fromJson(Map<String, dynamic> json) {
    final users = J.map(json['users']);
    final rooms = J.map(json['rooms']);
    final wallet = J.map(json['wallet_liabilities']);
    final deposits = J.map(json['deposits']);
    final withdrawals = J.map(json['withdrawals']);
    final tickets = J.map(json['tickets']);
    final security = J.map(json['security']);
    final revenue = J.map(json['platform_revenue']);
    return OwnerDashboard(
      usersTotal: J.integer(users['total']),
      usersByStatus: J.intMap(users['by_status']),
      usersNew7Days: J.integer(users['new_last_7_days']),
      roomsByStatus: J.intMap(rooms['by_status']),
      walletAvailable: J.integer(wallet['available']),
      walletReserved: J.integer(wallet['reserved']),
      depositsPendingCount: J.integer(deposits['pending_count']),
      depositsPendingAmount: J.integer(deposits['pending_amount']),
      depositsApproved30Days: J.integer(deposits['approved_last_30_days']),
      withdrawalsOpenCount: J.integer(withdrawals['open_count']),
      withdrawalsOpenAmount: J.integer(withdrawals['open_amount']),
      ticketsPending: J.integer(tickets['pending']),
      ticketsOpen: J.integer(tickets['open']),
      securityEvents24h: J.intMap(security['events_last_24h']),
      activeIpBlocks: J.integer(security['active_ip_blocks']),
      recentCritical: J
          .list(security['recent_critical'])
          .map((e) => CriticalEvent.fromJson(J.map(e)))
          .toList(),
      revenueNet: J.integer(revenue['net']),
      feesCollected: J.integer(revenue['fees_collected']),
      feesReversed: J.integer(revenue['fees_reversed']),
      settlementRemainders: J.integer(revenue['settlement_remainders']),
      generatedAt: J.date(json['generated_at']),
    );
  }

  final int usersTotal;
  final Map<String, int> usersByStatus;
  final int usersNew7Days;
  final Map<String, int> roomsByStatus;

  /// Toman.
  final int walletAvailable;
  final int walletReserved;
  final int depositsPendingCount;
  final int depositsPendingAmount;
  final int depositsApproved30Days;
  final int withdrawalsOpenCount;
  final int withdrawalsOpenAmount;
  final int ticketsPending;
  final int ticketsOpen;

  /// Count per severity (`info` / `warning` / `critical`).
  final Map<String, int> securityEvents24h;
  final int activeIpBlocks;
  final List<CriticalEvent> recentCritical;
  final int revenueNet;
  final int feesCollected;
  final int feesReversed;
  final int settlementRemainders;
  final DateTime? generatedAt;
}

/// Item of `security.recent_critical`.
class CriticalEvent {
  const CriticalEvent({required this.type, required this.ip, required this.at});

  factory CriticalEvent.fromJson(Map<String, dynamic> json) => CriticalEvent(
    type: J.str(json['type']),
    ip: J.strOrNull(json['ip']),
    at: J.date(json['at']),
  );

  final String type;
  final String? ip;
  final DateTime? at;
}

class DashboardRepository {
  DashboardRepository(this._api);
  final ApiClient _api;

  /// `GET /owner/dashboard`
  Future<OwnerDashboard> fetch() async => (await _api.get(
    '/owner/dashboard',
    parse: (d) => OwnerDashboard.fromJson(J.map(d)),
  )).data;
}

final dashboardRepositoryProvider = Provider(
  (ref) => DashboardRepository(ref.watch(apiClientProvider)),
);

final dashboardProvider = FutureProvider.autoDispose<OwnerDashboard>(
  (ref) => ref.watch(dashboardRepositoryProvider).fetch(),
);
