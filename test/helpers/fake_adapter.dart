import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A canned HTTP response returned by [FakeAdapter].
class FakeResponse {
  const FakeResponse(this.status, this.body, {this.headers = const {}});

  /// A `200` success envelope wrapping [data].
  factory FakeResponse.ok(Object? data, {String message = 'انجام شد.'}) =>
      FakeResponse(200, envelope(success: true, data: data, message: message));

  /// An error envelope with the given HTTP [status] and machine [code].
  factory FakeResponse.error(
    int status,
    String code, {
    String message = 'خطا',
    Map<String, Object?>? errors,
    Map<String, String> headers = const {},
  }) => FakeResponse(
    status,
    envelope(success: false, message: message, code: code, errors: errors),
    headers: headers,
  );

  final int status;
  final Object? body;
  final Map<String, String> headers;

  static Map<String, Object?> envelope({
    required bool success,
    String message = '',
    Object? data,
    Map<String, Object?>? errors,
    String? code,
  }) => {
    'success': success,
    'message': message,
    'data': data,
    'errors': errors,
    'code': code,
    'request_id': 'req-test',
  };
}

typedef FakeHandler = Future<FakeResponse> Function(RequestOptions options);

/// In-memory [HttpClientAdapter] that records requests and answers them with
/// a test-supplied handler.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  FakeHandler handler;
  final List<RequestOptions> requests = [];

  /// Requests whose path ends with [path].
  List<RequestOptions> to(String path) =>
      requests.where((r) => r.path.endsWith(path)).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final r = await handler(options);
    final raw = r.body is String;
    final body = raw ? r.body! as String : jsonEncode(r.body);
    return ResponseBody.fromString(
      body,
      r.status,
      headers: {
        Headers.contentTypeHeader: [
          raw ? 'text/html; charset=utf-8' : Headers.jsonContentType,
        ],
        for (final e in r.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Token payload in the shape of `data.tokens` from login/refresh.
Map<String, Object?> tokensJson(String access, String refresh) => {
  'access_token': access,
  'refresh_token': refresh,
  'token_type': 'Bearer',
  'expires_in': 900,
  'session_id': 'sess-1',
};

/// `GET /admin/me` payload.
Map<String, Object?> staffJson({
  String type = 'owner',
  bool mustChangePassword = false,
}) => {
  'id': '01JOWNER',
  'username': 'owner',
  'email': 'owner@example.com',
  'type': type,
  'status': 'active',
  'role': null,
  'permissions': <String>[],
  'must_change_password': mustChangePassword,
  'last_login_at': '2026-12-07T08:00:00Z',
  'created_at': '2026-01-01T00:00:00Z',
};
