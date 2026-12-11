import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';

/// A published (or draft) build of the player app, as returned by
/// `GET /admin/app-releases` and the create/update endpoints.
class AppRelease {
  const AppRelease({
    required this.id,
    required this.platform,
    required this.versionName,
    required this.buildNumber,
    this.minSupportedBuild,
    required this.isMandatory,
    this.title,
    required this.releaseNotes,
    required this.downloadUrl,
    this.fileSize,
    this.sha256,
    this.publishedAt,
    required this.published,
    this.archivedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory AppRelease.fromJson(Map<String, dynamic> json) => AppRelease(
    id: J.str(json['id']),
    platform: J.str(json['platform'], 'android'),
    versionName: J.str(json['version_name']),
    buildNumber: J.integer(json['build_number']),
    minSupportedBuild: J.intOrNull(json['min_supported_build']),
    isMandatory: J.boolean(json['is_mandatory']),
    title: J.strOrNull(json['title']),
    releaseNotes: J.str(json['release_notes']),
    downloadUrl: J.str(json['download_url']),
    fileSize: J.intOrNull(json['file_size']),
    sha256: J.strOrNull(json['sha256']),
    publishedAt: J.date(json['published_at']),
    published: J.boolean(json['published'], true),
    archivedAt: J.date(json['archived_at']),
    createdAt: J.date(json['created_at']),
    updatedAt: J.date(json['updated_at']),
  );

  final String id;

  /// `android` | `ios`.
  final String platform;
  final String versionName;

  /// Android versionCode; fixed after creation.
  final int buildNumber;

  /// Installed builds below this must update. Null = no minimum.
  final int? minSupportedBuild;

  /// Forces every older build to update.
  final bool isMandatory;
  final String? title;
  final String releaseNotes;
  final String downloadUrl;
  final int? fileSize;
  final String? sha256;
  final DateTime? publishedAt;

  /// False = draft that clients do not see.
  final bool published;
  final DateTime? archivedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

/// Body of `POST /admin/app-releases`. Optional fields are omitted when null.
class AppReleaseDraft {
  const AppReleaseDraft({
    this.platform = 'android',
    required this.versionName,
    required this.buildNumber,
    this.minSupportedBuild,
    this.isMandatory = false,
    this.title,
    required this.releaseNotes,
    required this.downloadUrl,
    this.fileSize,
    this.sha256,
    this.published = true,
  });

  final String platform;
  final String versionName;
  final int buildNumber;
  final int? minSupportedBuild;
  final bool isMandatory;
  final String? title;
  final String releaseNotes;
  final String downloadUrl;
  final int? fileSize;
  final String? sha256;
  final bool published;

  Map<String, dynamic> toJson() => {
    'platform': platform,
    'version_name': versionName,
    'build_number': buildNumber,
    'min_supported_build': ?minSupportedBuild,
    'is_mandatory': isMandatory,
    'title': ?title,
    'release_notes': releaseNotes,
    'download_url': downloadUrl,
    'file_size': ?fileSize,
    'sha256': ?sha256,
    'published': published,
  };
}

typedef AppReleasesQuery = ({String? platform, int page});

/// `/admin/app-releases*` — the releases the in-app updater offers
/// (`GET /app/update` on the player app).
class AppReleaseRepository {
  AppReleaseRepository(this._api);
  final ApiClient _api;

  /// `GET /admin/app-releases` — newest build first, archived excluded.
  Future<Paged<AppRelease>> list(AppReleasesQuery q) async => (await _api.get(
    '/admin/app-releases',
    query: {'platform': q.platform, 'page': q.page, 'per_page': 20},
    parse: (d) => Paged.fromData(d, AppRelease.fromJson),
  )).data;

  /// `POST /admin/app-releases`
  Future<ApiResult<AppRelease>> create(AppReleaseDraft draft) => _api.post(
    '/admin/app-releases',
    body: draft.toJson(),
    parse: (d) => AppRelease.fromJson(J.map(d)),
  );

  /// `PATCH /admin/app-releases/{id}` — only the given fields change;
  /// `platform` and `build_number` cannot be changed. A `null` value clears
  /// a nullable field (`title`, `min_supported_build`, `file_size`, `sha256`).
  Future<ApiResult<AppRelease>> update(
    String id,
    Map<String, Object?> changes,
  ) => _api.patch(
    '/admin/app-releases/$id',
    body: changes,
    parse: (d) => AppRelease.fromJson(J.map(d)),
  );

  /// `DELETE /admin/app-releases/{id}` — archives it; clients stop seeing it.
  Future<ApiResult<Object?>> archive(String id) =>
      _api.delete('/admin/app-releases/$id', parse: (d) => d);
}

final appReleaseRepositoryProvider = Provider(
  (ref) => AppReleaseRepository(ref.watch(apiClientProvider)),
);

final appReleasesProvider = FutureProvider.autoDispose
    .family<Paged<AppRelease>, AppReleasesQuery>(
      (ref, q) => ref.watch(appReleaseRepositoryProvider).list(q),
    );
