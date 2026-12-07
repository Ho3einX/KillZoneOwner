import '../l10n/fa.dart';
import 'api_envelope.dart';

/// Category of a failed request.
enum ApiErrorKind {
  /// The server answered with an error envelope (4xx/5xx).
  server,

  /// No connection / DNS / socket failure.
  network,

  /// The request timed out.
  timeout,

  /// The response was not a valid envelope.
  badResponse,

  /// The request was cancelled.
  cancelled,

  /// Anything else.
  unknown,
}

/// A failed API call, carrying the Persian message to show to the user.
class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
    this.requestId,
    this.retryAfter,
    this.data,
  });

  factory ApiException.fromEnvelope(
    ApiEnvelope env, {
    int? statusCode,
    int? retryAfter,
  }) => ApiException(
    kind: ApiErrorKind.server,
    message: env.message.isNotEmpty ? env.message : S.errUnknown,
    statusCode: statusCode,
    code: env.code,
    fieldErrors: env.errors,
    requestId: env.requestId,
    retryAfter: retryAfter,
    data: env.data,
  );

  const ApiException.network()
    : this(kind: ApiErrorKind.network, message: S.errNetwork);

  const ApiException.timeout()
    : this(kind: ApiErrorKind.timeout, message: S.errTimeout);

  final ApiErrorKind kind;

  /// Persian message to display (server message when available).
  final String message;

  final int? statusCode;

  /// Stable machine code from the envelope (e.g. `validation_failed`).
  final String? code;

  /// `{field: [Persian messages]}` for validation errors.
  final Map<String, List<String>> fieldErrors;

  final String? requestId;

  /// Seconds from the `Retry-After` header (429 responses).
  final int? retryAfter;

  /// The envelope `data` member of the error (e.g. push test `reason`).
  final Object? data;

  /// First validation message for [field], if any.
  String? fieldError(String field) {
    final list = fieldErrors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isOwnerOnly => code == 'owner_only';
  bool get isValidation => code == 'validation_failed';
  bool get isNotFound => statusCode == 404;
  bool get isModuleDisabled => code == 'module_disabled';

  /// Whether retrying the same request may succeed.
  bool get isRetryable =>
      kind == ApiErrorKind.network ||
      kind == ApiErrorKind.timeout ||
      (statusCode != null && (statusCode! >= 500 || statusCode == 429));

  @override
  String toString() =>
      'ApiException(kind: $kind, status: $statusCode, code: $code, message: $message)';
}
