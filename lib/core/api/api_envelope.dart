/// The uniform response envelope returned by every KILLZONE endpoint.
///
/// ```json
/// {"success": true, "message": "…", "data": {…}, "errors": null,
///  "code": null, "request_id": "…"}
/// ```
class ApiEnvelope {
  const ApiEnvelope({
    required this.success,
    required this.message,
    required this.data,
    required this.errors,
    required this.code,
    required this.requestId,
  });

  final bool success;

  /// Persian, human-readable message from the server's central catalog.
  final String message;

  /// Payload (object, list or null).
  final Object? data;

  /// Field validation errors: `{field: [Persian messages]}`.
  final Map<String, List<String>> errors;

  /// Stable English machine code (null on success).
  final String? code;

  final String? requestId;

  /// Returns true if [json] looks like an API envelope.
  static bool isEnvelope(Object? json) =>
      json is Map && json.containsKey('success') && json['success'] is bool;

  factory ApiEnvelope.fromJson(Map<String, dynamic> json) => ApiEnvelope(
    success: json['success'] == true,
    message: (json['message'] as String?) ?? '',
    data: json['data'],
    errors: parseErrors(json['errors']),
    code: json['code'] as String?,
    requestId: json['request_id'] as String?,
  );

  /// Normalises the `errors` member into `{field: [messages]}`.
  static Map<String, List<String>> parseErrors(Object? raw) {
    if (raw is! Map) return const {};
    final out = <String, List<String>>{};
    raw.forEach((key, value) {
      if (value is List) {
        out['$key'] = value.map((e) => '$e').toList();
      } else if (value != null) {
        out['$key'] = ['$value'];
      }
    });
    return out;
  }

  /// [data] as a JSON object (empty map when null / not an object).
  Map<String, dynamic> get dataMap =>
      data is Map ? Map<String, dynamic>.from(data! as Map) : const {};
}

/// A successful API result with its typed payload and the server message.
class ApiResult<T> {
  const ApiResult(this.data, this.message);

  final T data;
  final String message;
}
