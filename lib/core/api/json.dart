/// Tolerant JSON readers for API payloads.
abstract final class J {
  static Map<String, dynamic> map(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  static List<Object?> list(Object? v) => v is List ? v : const [];

  static String str(Object? v, [String fallback = '']) =>
      v == null ? fallback : '$v';

  static String? strOrNull(Object? v) => v == null ? null : '$v';

  static int integer(Object? v, [int fallback = 0]) => intOrNull(v) ?? fallback;

  static int? intOrNull(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static bool boolean(Object? v, [bool fallback = false]) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) return v == '1' || v.toLowerCase() == 'true';
    return fallback;
  }

  static DateTime? date(Object? v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toUtc() : null;

  static List<String> strings(Object? v) =>
      list(v).where((e) => e != null).map((e) => '$e').toList();

  /// `{key: int}` maps such as `by_status`. PHP serialises an empty
  /// associative array as `[]`, so lists are accepted and yield an empty map.
  static Map<String, int> intMap(Object? v) {
    if (v is! Map) return const {};
    return {for (final e in v.entries) '${e.key}': integer(e.value)};
  }

  /// Items of a `data.items` list response.
  static List<T> items<T>(
    Object? data,
    T Function(Map<String, dynamic> json) parse,
  ) => list(map(data)['items']).map((e) => parse(map(e))).toList();
}

/// `data.pagination` of list endpoints.
class Pagination {
  const Pagination({
    required this.page,
    required this.perPage,
    required this.total,
    required this.totalPages,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) => Pagination(
    page: J.integer(json['page'], 1),
    perPage: J.integer(json['per_page'], 20),
    total: J.integer(json['total']),
    totalPages: J.integer(json['total_pages'], 1),
  );

  final int page;
  final int perPage;
  final int total;
  final int totalPages;

  bool get hasNext => page < totalPages;
  bool get hasPrevious => page > 1;
}

/// A page of items plus optional pagination metadata.
class Paged<T> {
  const Paged(this.items, this.pagination);

  factory Paged.fromData(
    Object? data,
    T Function(Map<String, dynamic> json) parse,
  ) {
    final m = J.map(data);
    final p = m['pagination'];
    return Paged(
      J.items(data, parse),
      p is Map ? Pagination.fromJson(J.map(p)) : null,
    );
  }

  final List<T> items;
  final Pagination? pagination;
}
