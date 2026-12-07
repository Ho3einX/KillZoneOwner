import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';

/// One runtime settings group (`{group, values, sensitive}`).
class SettingsGroup {
  const SettingsGroup({
    required this.group,
    required this.values,
    required this.sensitive,
  });

  factory SettingsGroup.fromJson(
    Map<String, dynamic> json, {
    String? group,
    bool? sensitive,
  }) => SettingsGroup(
    group: group ?? J.str(json['group']),
    values: J.map(json['values']),
    sensitive: sensitive ?? J.boolean(json['sensitive']),
  );

  final String group;

  /// Raw values (bool / int / string / null / list / map).
  final Map<String, dynamic> values;

  /// Sensitive groups require `confirm_password` (Owner password) on save.
  final bool sensitive;
}

/// Result of `POST /owner/push/test`.
class PushTestResult {
  const PushTestResult({
    required this.ok,
    this.projectId,
    required this.message,
  });

  final bool ok;
  final String? projectId;
  final String message;
}

/// `/owner/settings*`, `/owner/modules`, `/owner/smtp/test`,
/// `/owner/push/test`.
class SettingsRepository {
  SettingsRepository(this._api);
  final ApiClient _api;

  /// `GET /owner/settings` — every group keyed by name (API order).
  Future<List<SettingsGroup>> all() async => (await _api.get(
    '/owner/settings',
    parse: (d) => [
      for (final e in J.map(d).entries)
        SettingsGroup.fromJson(J.map(e.value), group: e.key),
    ],
  )).data;

  /// `GET /owner/settings/{group}`
  Future<SettingsGroup> group(String group) async => (await _api.get(
    '/owner/settings/$group',
    parse: (d) => SettingsGroup.fromJson(J.map(d)),
  )).data;

  /// `PUT /owner/settings/{group}` with only the changed keys.
  Future<ApiResult<SettingsGroup>> update(
    String group,
    Map<String, dynamic> values, {
    String? confirmPassword,
    required bool sensitive,
  }) => _api.put(
    '/owner/settings/$group',
    body: {'values': values, 'confirm_password': ?confirmPassword},
    parse: (d) => SettingsGroup.fromJson(J.map(d), sensitive: sensitive),
  );

  /// `GET /owner/modules`
  Future<SettingsGroup> modules() async => (await _api.get(
    '/owner/modules',
    parse: (d) => SettingsGroup.fromJson(J.map(d)),
  )).data;

  /// `PUT /owner/modules` (`confirm_password` always required).
  Future<ApiResult<SettingsGroup>> updateModules(
    Map<String, bool> values,
    String confirmPassword,
  ) => _api.put(
    '/owner/modules',
    body: {'values': values, 'confirm_password': confirmPassword},
    parse: (d) => SettingsGroup.fromJson(J.map(d)),
  );

  /// `POST /owner/smtp/test`
  Future<String> testSmtp(String email) async => (await _api.post<Object?>(
    '/owner/smtp/test',
    body: {'email': email},
    parse: (d) => d,
  )).message;

  /// `POST /owner/push/test`
  Future<PushTestResult> testPush() async {
    final res = await _api.post('/owner/push/test', parse: (d) => J.map(d));
    return PushTestResult(
      ok: J.boolean(res.data['ok'], true),
      projectId: J.strOrNull(res.data['project_id']),
      message: res.message,
    );
  }
}

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(apiClientProvider)),
);

final allSettingsProvider = FutureProvider.autoDispose<List<SettingsGroup>>(
  (ref) => ref.watch(settingsRepositoryProvider).all(),
);

final settingsGroupProvider = FutureProvider.autoDispose
    .family<SettingsGroup, String>(
      (ref, group) => ref.watch(settingsRepositoryProvider).group(group),
    );

final modulesProvider = FutureProvider.autoDispose<SettingsGroup>(
  (ref) => ref.watch(settingsRepositoryProvider).modules(),
);
