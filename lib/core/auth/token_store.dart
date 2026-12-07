import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Token pair issued by `POST /admin/auth/login` and rotated by
/// `POST /admin/auth/refresh` (`data.tokens`).
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    this.accessExpiresAt,
    this.sessionId,
    this.tokenType = 'Bearer',
  });

  final String accessToken;

  /// Opaque, single-use refresh token. Reuse revokes the session server-side.
  final String refreshToken;

  final DateTime? accessExpiresAt;
  final String? sessionId;
  final String tokenType;

  /// Parses the `tokens` object of the login/refresh response.
  factory AuthTokens.fromApi(Map<String, dynamic> json, {DateTime? now}) {
    DateTime? expires = DateTime.tryParse('${json['access_expires_at'] ?? ''}')
        ?.toUtc();
    final expiresIn = json['expires_in'];
    if (expires == null && expiresIn is num) {
      expires = (now ?? DateTime.now().toUtc()).add(
        Duration(seconds: expiresIn.toInt()),
      );
    }
    return AuthTokens(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      accessExpiresAt: expires,
      sessionId: json['session_id'] as String?,
      tokenType: (json['token_type'] as String?) ?? 'Bearer',
    );
  }

  /// True when the access token is expired or about to expire within [skew].
  bool isAccessExpiring(Duration skew, {DateTime? now}) {
    final exp = accessExpiresAt;
    if (exp == null) return false;
    return !(now ?? DateTime.now().toUtc()).add(skew).isBefore(exp);
  }

  Map<String, dynamic> toStorage() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'access_expires_at': accessExpiresAt?.toIso8601String(),
    'session_id': sessionId,
    'token_type': tokenType,
  };

  factory AuthTokens.fromStorage(Map<String, dynamic> json) => AuthTokens(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    accessExpiresAt: DateTime.tryParse('${json['access_expires_at'] ?? ''}')
        ?.toUtc(),
    sessionId: json['session_id'] as String?,
    tokenType: (json['token_type'] as String?) ?? 'Bearer',
  );
}

/// Persists the session tokens and the stable device id.
abstract class TokenStore {
  Future<AuthTokens?> read();
  Future<void> write(AuthTokens tokens);
  Future<void> clear();

  /// Stable install id sent as `X-Device-Id` (generated once).
  Future<String> deviceId();
}

/// [TokenStore] backed by the platform keystore via flutter_secure_storage.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokensKey = 'kz_owner_tokens';
  static const _deviceKey = 'kz_owner_device_id';

  final FlutterSecureStorage _storage;
  AuthTokens? _cache;
  bool _loaded = false;
  String? _deviceId;

  @override
  Future<AuthTokens?> read() async {
    if (_loaded) return _cache;
    try {
      final raw = await _storage.read(key: _tokensKey);
      _cache = raw == null
          ? null
          : AuthTokens.fromStorage(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _cache = null;
    }
    _loaded = true;
    return _cache;
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    _cache = tokens;
    _loaded = true;
    await _storage.write(
      key: _tokensKey,
      value: jsonEncode(tokens.toStorage()),
    );
  }

  @override
  Future<void> clear() async {
    _cache = null;
    _loaded = true;
    await _storage.delete(key: _tokensKey);
  }

  @override
  Future<String> deviceId() async {
    if (_deviceId != null) return _deviceId!;
    var id = await _storage.read(key: _deviceKey);
    if (id == null || id.isEmpty) {
      id = 'owner-${const Uuid().v4()}';
      await _storage.write(key: _deviceKey, value: id);
    }
    return _deviceId = id;
  }
}

/// In-memory [TokenStore] (tests and previews).
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore({AuthTokens? initial, this.id = 'test-device-0001'})
    : _tokens = initial;

  AuthTokens? _tokens;
  final String id;

  @override
  Future<AuthTokens?> read() async => _tokens;

  @override
  Future<void> write(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<void> clear() async => _tokens = null;

  @override
  Future<String> deviceId() async => id;
}
