import 'dart:async';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../auth/token_store.dart';
import '../config/app_config.dart';
import '../l10n/fa.dart';
import 'api_envelope.dart';
import 'api_exception.dart';
import 'session_events.dart';

/// Request option keys used by [ApiClient] and [AuthInterceptor].
abstract final class ApiExtra {
  /// `false` to send the request without a bearer token.
  static const auth = 'kz_auth';

  /// Set after a request was replayed once following a token refresh.
  static const retried = 'kz_retried';
}

/// Thin typed wrapper around Dio implementing the KILLZONE envelope contract,
/// device headers, idempotency keys and refresh-token rotation.
class ApiClient {
  ApiClient({
    required this.tokenStore,
    required this.events,
    String? baseUrl,
    HttpClientAdapter? adapter,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()) {
    final options = BaseOptions(
      baseUrl: baseUrl ?? AppConfig.normalizedBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.receiveTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {
        'Accept': 'application/json',
        // Ask the server to render digits inside messages in Persian.
        'X-Digits': 'fa',
      },
    );
    dio = Dio(options);
    _refreshDio = Dio(options);
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      _refreshDio.httpClientAdapter = adapter;
    }
    dio.interceptors.add(AuthInterceptor(this));
  }

  late final Dio dio;
  late final Dio _refreshDio;
  final TokenStore tokenStore;
  final SessionEventBus events;
  final DateTime Function() _clock;

  Future<AuthTokens?>? _refreshing;

  DateTime now() => _clock();

  /// New random `Idempotency-Key` (8–128 chars `[A-Za-z0-9_-]`).
  static String newIdempotencyKey() => const Uuid().v4();

  // ── Public verbs ──────────────────────────────────────────────────────────

  Future<ApiResult<T>> get<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(Object? data) parse,
    bool authenticated = true,
  }) => _send(
    'GET',
    path,
    query: query,
    parse: parse,
    authenticated: authenticated,
  );

  Future<ApiResult<T>> post<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parse,
    String? idempotencyKey,
    bool authenticated = true,
  }) => _send(
    'POST',
    path,
    body: body,
    parse: parse,
    idempotencyKey: idempotencyKey,
    authenticated: authenticated,
  );

  Future<ApiResult<T>> put<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parse,
  }) => _send('PUT', path, body: body, parse: parse);

  Future<ApiResult<T>> patch<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parse,
  }) => _send('PATCH', path, body: body, parse: parse);

  Future<ApiResult<T>> delete<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parse,
  }) => _send('DELETE', path, body: body, parse: parse);

  Future<ApiResult<T>> _send<T>(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Object? body,
    required T Function(Object? data) parse,
    String? idempotencyKey,
    bool authenticated = true,
  }) async {
    final headers = <String, dynamic>{
      'X-Device-Id': await tokenStore.deviceId(),
      'Idempotency-Key': ?idempotencyKey,
    };
    final Response<dynamic> response;
    try {
      response = await dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query == null ? null : _cleanQuery(query),
        options: Options(
          method: method,
          headers: headers,
          extra: {ApiExtra.auth: authenticated},
        ),
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
    final env = parseEnvelope(response.data);
    if (env == null) {
      throw const ApiException(
        kind: ApiErrorKind.badResponse,
        message: S.errBadResponse,
      );
    }
    if (!env.success) {
      throw ApiException.fromEnvelope(env, statusCode: response.statusCode);
    }
    try {
      return ApiResult<T>(parse(env.data), env.message);
    } catch (_) {
      throw const ApiException(
        kind: ApiErrorKind.badResponse,
        message: S.errBadResponse,
      );
    }
  }

  static Map<String, dynamic> _cleanQuery(Map<String, dynamic> q) {
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.isEmpty) return;
      out[k] = v is bool ? (v ? 1 : 0) : v;
    });
    return out;
  }

  // ── Envelope / error parsing ──────────────────────────────────────────────

  /// Parses a response body into an [ApiEnvelope] (null if it is not one).
  static ApiEnvelope? parseEnvelope(Object? body) {
    if (!ApiEnvelope.isEnvelope(body)) return null;
    return ApiEnvelope.fromJson(Map<String, dynamic>.from(body! as Map));
  }

  /// Maps a Dio failure to an [ApiException] carrying a Persian message.
  static ApiException toApiException(DioException e) {
    if (e.error is ApiException) return e.error! as ApiException;
    final response = e.response;
    if (response != null) {
      final retryAfter = int.tryParse(
        response.headers.value('retry-after') ?? '',
      );
      final env = parseEnvelope(response.data);
      if (env != null) {
        return ApiException.fromEnvelope(
          env,
          statusCode: response.statusCode,
          retryAfter: retryAfter,
        );
      }
      final status = response.statusCode ?? 0;
      return ApiException(
        kind: status >= 500 ? ApiErrorKind.server : ApiErrorKind.badResponse,
        message: status >= 500 ? S.errServer : S.errBadResponse,
        statusCode: status,
        retryAfter: retryAfter,
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException.timeout();
      case DioExceptionType.cancel:
        return const ApiException(
          kind: ApiErrorKind.cancelled,
          message: S.errCancelled,
        );
      case DioExceptionType.connectionError:
        return const ApiException.network();
      case DioExceptionType.badCertificate:
      case DioExceptionType.badResponse:
        return const ApiException(
          kind: ApiErrorKind.badResponse,
          message: S.errBadResponse,
        );
      case DioExceptionType.unknown:
        return const ApiException.network();
    }
  }

  // ── Token refresh (single flight) ─────────────────────────────────────────

  /// Rotates the refresh token via `POST /admin/auth/refresh`.
  ///
  /// Concurrent callers share one in-flight request so a single-use refresh
  /// token is never sent twice. Returns the new tokens, or null if there is no
  /// session. Throws [ApiException] on failure; a 401/422 from the refresh
  /// endpoint clears the stored session and emits [SessionEnded].
  Future<AuthTokens?> refreshTokens() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<AuthTokens?> _doRefresh() async {
    final current = await tokenStore.read();
    if (current == null) return null;
    try {
      final response = await _refreshDio.post<dynamic>(
        '/admin/auth/refresh',
        data: {'refresh_token': current.refreshToken},
        options: Options(headers: {'X-Device-Id': await tokenStore.deviceId()}),
      );
      final env = parseEnvelope(response.data);
      final tokens = env?.dataMap['tokens'];
      if (env == null || !env.success || tokens is! Map) {
        throw const ApiException(
          kind: ApiErrorKind.badResponse,
          message: S.errBadResponse,
        );
      }
      final next = AuthTokens.fromApi(
        Map<String, dynamic>.from(tokens),
        now: now(),
      );
      await tokenStore.write(next);
      return next;
    } on DioException catch (e) {
      final ex = toApiException(e);
      final status = ex.statusCode;
      if (status == 401 || status == 422 || status == 403) {
        // refresh_invalid / refresh_token_reused / banned: session is gone.
        await tokenStore.clear();
        events.emit(SessionEnded(ex.message));
      }
      throw ex;
    }
  }
}

/// Attaches the bearer token, refreshes it proactively before expiry and
/// reactively on `401 token_expired`, then replays the request once.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._client);

  final ApiClient _client;

  static const _refreshableCodes = {'token_expired', 'token_invalid'};
  static const _sessionEndCodes = {
    'session_revoked',
    'unauthenticated',
    'refresh_invalid',
    'refresh_token_reused',
  };
  static const _accountBlockedCodes = {
    'account_banned',
    'account_suspended',
    'account_inactive',
  };

  bool _wantsAuth(RequestOptions o) => o.extra[ApiExtra.auth] != false;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_wantsAuth(options)) return handler.next(options);
    var tokens = await _client.tokenStore.read();
    if (tokens != null &&
        tokens.isAccessExpiring(AppConfig.refreshSkew, now: _client.now())) {
      try {
        tokens = await _client.refreshTokens();
      } on ApiException catch (e) {
        // A network failure here should not kill the session; let the
        // request go out and surface the real error.
        if (e.statusCode == 401 || e.statusCode == 422) {
          return handler.reject(
            DioException(requestOptions: options, error: e),
          );
        }
      }
    }
    if (tokens != null) {
      options.headers['Authorization'] =
          '${tokens.tokenType} ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final response = err.response;
    if (response == null || !_wantsAuth(options)) return handler.next(err);
    final env = ApiClient.parseEnvelope(response.data);
    final code = env?.code;
    final status = response.statusCode;

    if (status == 401) {
      final canRetry =
          options.extra[ApiExtra.retried] != true &&
          (code == null || _refreshableCodes.contains(code));
      if (canRetry) {
        try {
          final tokens = await _client.refreshTokens();
          if (tokens != null) {
            options.extra[ApiExtra.retried] = true;
            options.headers['Authorization'] =
                '${tokens.tokenType} ${tokens.accessToken}';
            final replay = await _client.dio.fetch<dynamic>(options);
            return handler.resolve(replay);
          }
        } on ApiException catch (e) {
          return handler.next(
            DioException(
              requestOptions: options,
              response: response,
              error: e,
              type: DioExceptionType.badResponse,
            ),
          );
        } on DioException catch (e) {
          return handler.next(e);
        }
      }
      if (code == null ||
          _sessionEndCodes.contains(code) ||
          _refreshableCodes.contains(code)) {
        await _client.tokenStore.clear();
        _client.events.emit(
          SessionEnded(
            env?.message.isNotEmpty == true
                ? env!.message
                : S.errSessionExpired,
          ),
        );
      }
    } else if (status == 403) {
      if (code == 'must_change_password') {
        _client.events.emit(const PasswordChangeRequired());
      } else if (_accountBlockedCodes.contains(code)) {
        await _client.tokenStore.clear();
        _client.events.emit(SessionEnded(env?.message ?? S.errSessionExpired));
      }
    }
    handler.next(err);
  }
}
