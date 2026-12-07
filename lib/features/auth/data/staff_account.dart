import '../../../core/api/json.dart';

/// `{id, name, slug}` role summary embedded in staff accounts.
class RoleRef {
  const RoleRef({required this.id, required this.name, required this.slug});

  factory RoleRef.fromJson(Map<String, dynamic> json) => RoleRef(
    id: J.integer(json['id']),
    name: J.str(json['name']),
    slug: J.str(json['slug']),
  );

  final int id;
  final String name;
  final String slug;
}

/// Staff account as returned by `GET /admin/me` and the `/owner/admins*`
/// endpoints.
class StaffAccount {
  const StaffAccount({
    required this.id,
    required this.username,
    required this.email,
    required this.type,
    required this.status,
    required this.role,
    required this.permissions,
    required this.mustChangePassword,
    required this.lastLoginAt,
    required this.createdAt,
  });

  factory StaffAccount.fromJson(Map<String, dynamic> json) => StaffAccount(
    id: J.str(json['id']),
    username: J.str(json['username']),
    email: J.strOrNull(json['email']),
    type: J.str(json['type'], 'admin'),
    status: J.str(json['status'], 'active'),
    role: json['role'] is Map ? RoleRef.fromJson(J.map(json['role'])) : null,
    permissions: J.strings(json['permissions']),
    mustChangePassword: J.boolean(json['must_change_password']),
    lastLoginAt: J.date(json['last_login_at']),
    createdAt: J.date(json['created_at']),
  );

  final String id;
  final String username;
  final String? email;

  /// `admin` or `owner`.
  final String type;

  /// `active` or `disabled`.
  final String status;
  final RoleRef? role;
  final List<String> permissions;
  final bool mustChangePassword;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;

  bool get isOwner => type == 'owner';
  bool get isActive => status == 'active';
}

/// `data.account` of `POST /admin/auth/login`.
class LoginAccount {
  const LoginAccount({
    required this.id,
    required this.username,
    required this.type,
    required this.mustChangePassword,
    required this.permissions,
  });

  factory LoginAccount.fromJson(Map<String, dynamic> json) => LoginAccount(
    id: J.str(json['id']),
    username: J.str(json['username']),
    type: J.str(json['type']),
    mustChangePassword: J.boolean(json['must_change_password']),
    permissions: J.strings(json['permissions']),
  );

  final String id;
  final String username;
  final String type;
  final bool mustChangePassword;
  final List<String> permissions;
}
