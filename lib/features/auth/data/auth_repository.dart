import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_envelope.dart';
import '../../../core/api/json.dart';
import '../../../core/auth/token_store.dart';
import '../../../core/config/app_config.dart';
import 'staff_account.dart';

/// Result of a successful login.
class LoginResult {
  const LoginResult(this.tokens, this.account, this.message);

  final AuthTokens tokens;
  final LoginAccount account;
  final String message;
}

/// Owner authentication endpoints (the staff password login flow):
///
/// * `POST /admin/auth/login`
/// * `POST /admin/auth/refresh` (handled by [ApiClient.refreshTokens])
/// * `POST /admin/auth/logout`
/// * `POST /admin/auth/change-password`
/// * `GET  /admin/me`
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Device fields sent with the login request (all optional server-side).
  static Map<String, String> deviceFields() {
    final os = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'fuchsia',
    };
    return {
      'device_name': kIsWeb ? 'KILLZONE Owner (web)' : 'KILLZONE Owner ($os)',
      'os': kIsWeb ? 'web' : os,
      'app_version': AppConfig.appVersion,
    };
  }

  Future<LoginResult> login(String username, String password) async {
    final res = await _api.post<LoginResult>(
      '/admin/auth/login',
      authenticated: false,
      body: {'username': username, 'password': password, ...deviceFields()},
      parse: (data) {
        final m = J.map(data);
        return LoginResult(
          AuthTokens.fromApi(J.map(m['tokens']), now: _api.now()),
          LoginAccount.fromJson(J.map(m['account'])),
          '',
        );
      },
    );
    return LoginResult(res.data.tokens, res.data.account, res.message);
  }

  Future<StaffAccount> me() async {
    final res = await _api.get<StaffAccount>(
      '/admin/me',
      parse: (d) => StaffAccount.fromJson(J.map(d)),
    );
    return res.data;
  }

  Future<String> logout() async {
    final res = await _api.post<Object?>('/admin/auth/logout', parse: (d) => d);
    return res.message;
  }

  Future<ApiResult<Object?>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _api.post<Object?>(
    '/admin/auth/change-password',
    body: {'current_password': currentPassword, 'new_password': newPassword},
    parse: (d) => d,
  );
}
