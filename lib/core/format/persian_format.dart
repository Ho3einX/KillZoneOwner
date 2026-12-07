import 'package:shamsi_date/shamsi_date.dart';

/// Persian display formatting: digits, numbers, money (Toman) and Jalali dates.
///
/// The API always returns Latin digits, integer Toman amounts and ISO-8601 UTC
/// timestamps. Rendering happens in the display timezone `Asia/Tehran`
/// (UTC+03:30, no DST since 2022) as documented in api.md › Conventions.
abstract final class PersianFormat {
  static const _latin = '0123456789';
  static const _persian = '۰۱۲۳۴۵۶۷۸۹';
  static const _arabic = '٠١٢٣٤٥٦٧٨٩';

  /// Persian thousands separator (U+066C).
  static const thousandsSeparator = '٬';

  /// Offset of the display timezone (Asia/Tehran).
  static const tehranOffset = Duration(hours: 3, minutes: 30);

  static const _monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  /// Converts every Latin digit in [input] to a Persian digit.
  static String digits(Object? input) {
    final s = input?.toString() ?? '';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = _latin.indexOf(ch);
      b.write(i >= 0 ? _persian[i] : ch);
    }
    return b.toString();
  }

  /// Converts Persian / Arabic-Indic digits to Latin digits (for parsing input).
  static String toLatinDigits(String input) {
    final b = StringBuffer();
    for (final ch in input.split('')) {
      var i = _persian.indexOf(ch);
      if (i < 0) i = _arabic.indexOf(ch);
      b.write(i >= 0 ? _latin[i] : ch);
    }
    return b.toString();
  }

  /// Parses an integer typed with Latin, Persian or Arabic digits and optional
  /// thousands separators. Returns null if it is not a valid integer.
  static int? parseInt(String input) {
    final normalized = toLatinDigits(input.trim())
        .replaceAll(RegExp('[,٬،\\s]'), '');
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  /// Formats [value] with Persian digits and thousands separators.
  static String number(num? value) {
    if (value == null) return '—';
    final negative = value < 0;
    final raw = value.abs().toStringAsFixed(0);
    final b = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) b.write(thousandsSeparator);
      b.write(raw[i]);
    }
    return '${negative ? '−' : ''}${digits(b.toString())}';
  }

  /// Formats an integer Toman amount, e.g. `۱۲٬۰۰۰ تومان`.
  static String toman(num? value) =>
      value == null ? '—' : '${number(value)} تومان';

  /// Formats basis points as a Persian percentage, e.g. 1000 → `۱۰٪`.
  static String bps(int? value) {
    if (value == null) return '—';
    final pct = value / 100;
    final text = pct == pct.roundToDouble()
        ? pct.toStringAsFixed(0)
        : pct.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '');
    return '${digits(text.replaceAll('.', '٫'))}٪';
  }

  /// Converts a UTC instant to Tehran wall-clock time.
  static DateTime toTehran(DateTime utc) => utc.toUtc().add(tehranOffset);

  /// Parses an ISO-8601 timestamp from the API (UTC). Returns null on failure.
  static DateTime? parseUtc(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso)?.toUtc();
  }

  /// Jalali date, e.g. `۱۶ آذر ۱۴۰۵`.
  static String date(DateTime? utc) {
    if (utc == null) return '—';
    final t = toTehran(utc);
    final jd = Gregorian(t.year, t.month, t.day).toJalali();
    return '${digits(jd.day)} ${_monthNames[jd.month - 1]} ${digits(jd.year)}';
  }

  /// Jalali date and time, e.g. `۱۶ آذر ۱۴۰۵، ساعت ۱۴:۳۰`.
  static String dateTime(DateTime? utc) {
    if (utc == null) return '—';
    final t = toTehran(utc);
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '${date(utc)}، ساعت ${digits('$hh:$mm')}';
  }

  /// Short numeric Jalali date, e.g. `۱۴۰۵/۰۹/۱۶`.
  static String shortDate(DateTime? utc) {
    if (utc == null) return '—';
    final t = toTehran(utc);
    final j = Gregorian(t.year, t.month, t.day).toJalali();
    final mm = j.month.toString().padLeft(2, '0');
    final dd = j.day.toString().padLeft(2, '0');
    return digits('${j.year}/$mm/$dd');
  }

  /// Human friendly remaining duration, e.g. `۲۹ روز و ۳ ساعت`.
  static String duration(int seconds) {
    if (seconds <= 0) return 'به پایان رسیده';
    final days = seconds ~/ 86400;
    final hours = (seconds % 86400) ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final parts = <String>[];
    if (days > 0) parts.add('${digits(days)} روز');
    if (hours > 0) parts.add('${digits(hours)} ساعت');
    if (days == 0 && minutes > 0) parts.add('${digits(minutes)} دقیقه');
    if (parts.isEmpty) return 'کمتر از یک دقیقه';
    return parts.join(' و ');
  }
}
