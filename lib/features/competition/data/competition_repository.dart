import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';

/// Rank tier (`GET /rankings/tiers` items, `PUT /owner/rank-tiers` result).
class RankTier {
  const RankTier({
    this.id,
    required this.name,
    this.iconFileId,
    this.order,
    required this.minScore,
    this.maxScore,
    this.leaderboardSize,
  });

  factory RankTier.fromJson(Map<String, dynamic> json) => RankTier(
    id: J.intOrNull(json['id']),
    name: J.str(json['name']),
    iconFileId: json['icon_file_id'],
    order: J.intOrNull(json['order']),
    minScore: J.integer(json['min_score']),
    maxScore: J.intOrNull(json['max_score']),
    leaderboardSize: J.intOrNull(json['leaderboard_size']),
  );

  final int? id;
  final String name;

  /// Passed through unchanged (no upload flow in the Owner API).
  final Object? iconFileId;
  final int? order;
  final int minScore;

  /// Null = unbounded (last tier only).
  final int? maxScore;
  final int? leaderboardSize;

  /// Request item of `PUT /owner/rank-tiers`:
  /// `{name, min_score, max_score?, leaderboard_size (1–500), icon_file_id?}`.
  Map<String, dynamic> toRequest() => {
    'name': name,
    'min_score': minScore,
    'max_score': ?maxScore,
    'leaderboard_size': ?leaderboardSize,
    'icon_file_id': ?iconFileId,
  };
}

/// `GET` / `PUT /owner/seasons/config` payload (current season + config).
class SeasonConfig {
  const SeasonConfig({
    required this.id,
    required this.number,
    required this.name,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.archivedAt,
    required this.secondsRemaining,
    required this.lengthDays,
    required this.autoRollover,
    required this.rolloverRule,
  });

  factory SeasonConfig.fromJson(Map<String, dynamic> json) => SeasonConfig(
    id: J.integer(json['id']),
    number: J.integer(json['number']),
    name: J.str(json['name']),
    status: J.str(json['status']),
    startsAt: J.date(json['starts_at']),
    endsAt: J.date(json['ends_at']),
    archivedAt: J.date(json['archived_at']),
    secondsRemaining: J.integer(json['seconds_remaining']),
    lengthDays: J.integer(json['length_days'], 30),
    autoRollover: J.boolean(json['auto_rollover']),
    rolloverRule: J.strOrNull(json['rollover_rule']),
  );

  final int id;
  final int number;
  final String name;
  final String status;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? archivedAt;
  final int secondsRemaining;
  final int lengthDays;
  final bool autoRollover;
  final String? rolloverRule;
}

/// `data` of `POST /owner/seasons/rollover`.
class RolloverResult {
  const RolloverResult({
    required this.rolloverId,
    required this.fromSeason,
    required this.toSeason,
    required this.usersAffected,
  });

  factory RolloverResult.fromJson(Map<String, dynamic> json) => RolloverResult(
    rolloverId: J.str(json['rollover_id']),
    fromSeason: J.integer(json['from_season']),
    toSeason: J.integer(json['to_season']),
    usersAffected: J.integer(json['users_affected']),
  );

  final String rolloverId;
  final int fromSeason;
  final int toSeason;
  final int usersAffected;
}

/// Ticket category (`/owner/ticket-categories*`).
class TicketCategory {
  const TicketCategory({
    required this.id,
    required this.code,
    required this.name,
    required this.active,
    required this.sortOrder,
  });

  factory TicketCategory.fromJson(Map<String, dynamic> json) => TicketCategory(
    id: J.integer(json['id']),
    code: J.str(json['code']),
    name: J.str(json['name']),
    active: J.boolean(json['active'], true),
    sortOrder: J.integer(json['sort_order']),
  );

  final int id;
  final String code;
  final String name;
  final bool active;
  final int sortOrder;
}

/// Rank tiers, seasons and ticket categories.
class CompetitionRepository {
  CompetitionRepository(this._api);
  final ApiClient _api;

  /// Current tiers, read from `GET /rankings/tiers` (the Owner-accessible read
  /// counterpart of `PUT /owner/rank-tiers`; there is no `/owner` GET).
  Future<List<RankTier>> tiers() async => (await _api.get(
    '/rankings/tiers',
    parse: (d) => J.items(d, RankTier.fromJson),
  )).data;

  /// `PUT /owner/rank-tiers` — replaces the whole configuration.
  Future<ApiResult<List<RankTier>>> replaceTiers(List<RankTier> tiers) =>
      _api.put(
        '/owner/rank-tiers',
        body: {
          'tiers': [for (final t in tiers) t.toRequest()],
        },
        parse: (d) => J.items(d, RankTier.fromJson),
      );

  /// `GET /owner/seasons/config`
  Future<SeasonConfig> seasonConfig() async => (await _api.get(
    '/owner/seasons/config',
    parse: (d) => SeasonConfig.fromJson(J.map(d)),
  )).data;

  /// `PUT /owner/seasons/config`
  Future<ApiResult<SeasonConfig>> updateSeasonConfig({
    required int lengthDays,
    required bool autoRollover,
    bool? applyToCurrent,
  }) => _api.put(
    '/owner/seasons/config',
    body: {
      'length_days': lengthDays,
      'auto_rollover': autoRollover,
      'apply_to_current': ?applyToCurrent,
    },
    parse: (d) => SeasonConfig.fromJson(J.map(d)),
  );

  /// `POST /owner/seasons/rollover` (Idempotency-Key required).
  Future<ApiResult<RolloverResult>> rollover({
    required int seasonId,
    required String idempotencyKey,
  }) => _api.post(
    '/owner/seasons/rollover',
    body: {'confirm': true, 'season_id': seasonId},
    idempotencyKey: idempotencyKey,
    parse: (d) => RolloverResult.fromJson(J.map(d)),
  );

  Future<List<TicketCategory>> ticketCategories() async => (await _api.get(
    '/owner/ticket-categories',
    parse: (d) => J.items(d, TicketCategory.fromJson),
  )).data;

  Future<ApiResult<TicketCategory>> createTicketCategory({
    required String code,
    required String name,
    bool? active,
    int? sortOrder,
  }) => _api.post(
    '/owner/ticket-categories',
    body: {
      'code': code,
      'name': name,
      'active': ?active,
      'sort_order': ?sortOrder,
    },
    parse: (d) => TicketCategory.fromJson(J.map(d)),
  );

  Future<ApiResult<TicketCategory>> updateTicketCategory(
    int id, {
    String? name,
    bool? active,
    int? sortOrder,
  }) => _api.patch(
    '/owner/ticket-categories/$id',
    body: {'name': ?name, 'active': ?active, 'sort_order': ?sortOrder},
    parse: (d) => TicketCategory.fromJson(J.map(d)),
  );
}

final competitionRepositoryProvider = Provider(
  (ref) => CompetitionRepository(ref.watch(apiClientProvider)),
);

final rankTiersProvider = FutureProvider.autoDispose<List<RankTier>>(
  (ref) => ref.watch(competitionRepositoryProvider).tiers(),
);

final seasonConfigProvider = FutureProvider.autoDispose<SeasonConfig>(
  (ref) => ref.watch(competitionRepositoryProvider).seasonConfig(),
);

final ticketCategoriesProvider =
    FutureProvider.autoDispose<List<TicketCategory>>(
      (ref) => ref.watch(competitionRepositoryProvider).ticketCategories(),
    );
