import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';

/// Item of `GET /owner/ip-blocks`.
class IpBlock {
  const IpBlock({
    required this.id,
    required this.ip,
    required this.reason,
    required this.source,
    required this.active,
    required this.permanent,
    required this.expiresAt,
    required this.createdAt,
    required this.unblockedAt,
  });

  factory IpBlock.fromJson(Map<String, dynamic> json) => IpBlock(
    id: J.integer(json['id']),
    ip: J.str(json['ip']),
    reason: J.strOrNull(json['reason']),
    source: J.str(json['source']),
    active: J.boolean(json['active']),
    permanent: J.boolean(json['permanent']),
    expiresAt: J.date(json['expires_at']),
    createdAt: J.date(json['created_at']),
    unblockedAt: J.date(json['unblocked_at']),
  );

  final int id;
  final String ip;
  final String? reason;

  /// `manual` or `auto`.
  final String source;
  final bool active;
  final bool permanent;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final DateTime? unblockedAt;
}

/// Item of `GET /owner/sessions`.
class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.current,
    required this.deviceName,
    required this.os,
    required this.osVersion,
    required this.appVersion,
    required this.ip,
    required this.lastIp,
    required this.loginAt,
    required this.lastActiveAt,
    required this.revokedAt,
  });

  factory DeviceSession.fromJson(Map<String, dynamic> json) => DeviceSession(
    id: J.str(json['id']),
    current: J.boolean(json['current']),
    deviceName: J.strOrNull(json['device_name']),
    os: J.strOrNull(json['os']),
    osVersion: J.strOrNull(json['os_version']),
    appVersion: J.strOrNull(json['app_version']),
    ip: J.strOrNull(json['ip']),
    lastIp: J.strOrNull(json['last_ip']),
    loginAt: J.date(json['login_at']),
    lastActiveAt: J.date(json['last_active_at']),
    revokedAt: J.date(json['revoked_at']),
  );

  final String id;
  final bool current;
  final String? deviceName;
  final String? os;
  final String? osVersion;
  final String? appVersion;
  final String? ip;
  final String? lastIp;
  final DateTime? loginAt;
  final DateTime? lastActiveAt;
  final DateTime? revokedAt;

  bool get isRevoked => revokedAt != null;
}

/// ISO-8601 UTC without fractional seconds, e.g. `2026-12-06T10:00:00Z`.
String isoUtc(DateTime t) {
  final u = t.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${u.year.toString().padLeft(4, '0')}-${two(u.month)}-${two(u.day)}'
      'T${two(u.hour)}:${two(u.minute)}:${two(u.second)}Z';
}

typedef IpBlocksQuery = ({bool? active, String? ip, int page});

typedef SessionsQuery = ({
  String accountType,
  String accountId,
  bool includeRevoked,
  int page,
});

/// `/owner/ip-blocks*` and `/owner/sessions*`.
class SecurityRepository {
  SecurityRepository(this._api);
  final ApiClient _api;

  Future<Paged<IpBlock>> ipBlocks(IpBlocksQuery q) async => (await _api.get(
    '/owner/ip-blocks',
    query: {'active': q.active, 'ip': q.ip, 'page': q.page, 'per_page': 20},
    parse: (d) => Paged.fromData(d, IpBlock.fromJson),
  )).data;

  Future<ApiResult<IpBlock>> blockIp({
    required String ip,
    required String reason,
    DateTime? expiresAt,
  }) => _api.post(
    '/owner/ip-blocks',
    body: {
      'ip': ip,
      'reason': reason,
      'expires_at': expiresAt == null ? null : isoUtc(expiresAt),
    },
    parse: (d) => IpBlock.fromJson(J.map(d)),
  );

  Future<ApiResult<Object?>> unblockIp(int id, {String? reason}) => _api.delete(
    '/owner/ip-blocks/$id',
    body: {'reason': ?reason},
    parse: (d) => d,
  );

  Future<Paged<DeviceSession>> sessions(SessionsQuery q) async =>
      (await _api.get(
        '/owner/sessions',
        query: {
          'account_type': q.accountType,
          'account_id': q.accountId,
          'include_revoked': q.includeRevoked,
          'page': q.page,
          'per_page': 20,
        },
        parse: (d) => Paged.fromData(d, DeviceSession.fromJson),
      )).data;

  /// `POST /owner/sessions/revoke-account` → `data.revoked`.
  Future<ApiResult<int>> revokeAccount(String accountType, String accountId) =>
      _api.post(
        '/owner/sessions/revoke-account',
        body: {'account_type': accountType, 'account_id': accountId},
        parse: (d) => J.integer(J.map(d)['revoked']),
      );

  Future<ApiResult<Object?>> revokeSession(String id) =>
      _api.delete('/owner/sessions/$id', parse: (d) => d);
}

final securityRepositoryProvider = Provider(
  (ref) => SecurityRepository(ref.watch(apiClientProvider)),
);

final ipBlocksProvider = FutureProvider.autoDispose
    .family<Paged<IpBlock>, IpBlocksQuery>(
      (ref, q) => ref.watch(securityRepositoryProvider).ipBlocks(q),
    );

final sessionsProvider = FutureProvider.autoDispose
    .family<Paged<DeviceSession>, SessionsQuery>(
      (ref, q) => ref.watch(securityRepositoryProvider).sessions(q),
    );
