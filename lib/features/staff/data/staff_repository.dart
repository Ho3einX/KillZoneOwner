import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/providers.dart';
import '../../auth/data/staff_account.dart';

/// Item of `GET /owner/permissions`.
class Permission {
  const Permission({
    required this.code,
    required this.module,
    required this.ownerOnly,
  });

  factory Permission.fromJson(Map<String, dynamic> json) => Permission(
    code: J.str(json['code']),
    module: J.str(json['module']),
    ownerOnly: J.boolean(json['owner_only']),
  );

  final String code;
  final String module;
  final bool ownerOnly;
}

/// Item of `GET /owner/roles`.
class Role {
  const Role({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.isBuiltin,
    required this.permissions,
    required this.adminsCount,
  });

  factory Role.fromJson(Map<String, dynamic> json) => Role(
    id: J.integer(json['id']),
    name: J.str(json['name']),
    slug: J.str(json['slug']),
    description: J.strOrNull(json['description']),
    isBuiltin: J.boolean(json['is_builtin']),
    permissions: J.strings(json['permissions']),
    adminsCount: J.integer(json['admins_count']),
  );

  final int id;
  final String name;
  final String slug;
  final String? description;
  final bool isBuiltin;
  final List<String> permissions;
  final int adminsCount;
}

/// Query of `GET /owner/admins`.
typedef AdminsQuery = ({String? status, int page});

/// `/owner/admins*`, `/owner/roles*`, `/owner/permissions`.
class StaffRepository {
  StaffRepository(this._api);
  final ApiClient _api;

  static StaffAccount _admin(Object? d) => StaffAccount.fromJson(J.map(d));

  Future<Paged<StaffAccount>> admins(AdminsQuery q) async => (await _api.get(
    '/owner/admins',
    query: {'status': q.status, 'page': q.page, 'per_page': 20},
    parse: (d) => Paged.fromData(d, StaffAccount.fromJson),
  )).data;

  Future<StaffAccount> admin(String id) async =>
      (await _api.get('/owner/admins/$id', parse: _admin)).data;

  Future<ApiResult<StaffAccount>> createAdmin({
    required String email,
    int? roleId,
  }) => _api.post(
    '/owner/admins',
    body: {'email': email, 'role_id': ?roleId},
    parse: _admin,
  );

  /// `role_id: null` removes the role.
  Future<ApiResult<StaffAccount>> updateAdminRole(String id, int? roleId) =>
      _api.patch('/owner/admins/$id', body: {'role_id': roleId}, parse: _admin);

  Future<ApiResult<StaffAccount>> disableAdmin(String id) =>
      _api.post('/owner/admins/$id/disable', parse: _admin);

  Future<ApiResult<StaffAccount>> enableAdmin(String id) =>
      _api.post('/owner/admins/$id/enable', parse: _admin);

  Future<ApiResult<Object?>> resetAdminPassword(String id) =>
      _api.post('/owner/admins/$id/reset-password', parse: (d) => d);

  Future<List<Permission>> permissions() async => (await _api.get(
    '/owner/permissions',
    parse: (d) => J.items(d, Permission.fromJson),
  )).data;

  Future<List<Role>> roles() async => (await _api.get(
    '/owner/roles',
    parse: (d) => J.items(d, Role.fromJson),
  )).data;

  Future<ApiResult<Role>> createRole({
    required String name,
    String? description,
    required List<String> permissions,
  }) => _api.post(
    '/owner/roles',
    body: {
      'name': name,
      'description': ?description,
      'permissions': permissions,
    },
    parse: (d) => Role.fromJson(J.map(d)),
  );

  Future<ApiResult<Role>> updateRole(
    int id, {
    String? name,
    String? description,
    List<String>? permissions,
  }) => _api.patch(
    '/owner/roles/$id',
    body: {
      'name': ?name,
      'description': ?description,
      'permissions': ?permissions,
    },
    parse: (d) => Role.fromJson(J.map(d)),
  );

  Future<ApiResult<Object?>> deleteRole(int id) =>
      _api.delete('/owner/roles/$id', parse: (d) => d);
}

final staffRepositoryProvider = Provider(
  (ref) => StaffRepository(ref.watch(apiClientProvider)),
);

final adminsProvider = FutureProvider.autoDispose
    .family<Paged<StaffAccount>, AdminsQuery>(
      (ref, q) => ref.watch(staffRepositoryProvider).admins(q),
    );

final adminProvider = FutureProvider.autoDispose.family<StaffAccount, String>(
  (ref, id) => ref.watch(staffRepositoryProvider).admin(id),
);

final rolesProvider = FutureProvider.autoDispose<List<Role>>(
  (ref) => ref.watch(staffRepositoryProvider).roles(),
);

final permissionsProvider = FutureProvider.autoDispose<List<Permission>>(
  (ref) => ref.watch(staffRepositoryProvider).permissions(),
);
