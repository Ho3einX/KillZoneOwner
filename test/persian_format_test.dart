import 'package:flutter_test/flutter_test.dart';
import 'package:killzone_owner/core/format/persian_format.dart';

void main() {
  group('digits', () {
    test('Latin → Persian', () {
      expect(PersianFormat.digits('0123456789'), '۰۱۲۳۴۵۶۷۸۹');
      expect(PersianFormat.digits('IP 10.0.0.1'), 'IP ۱۰.۰.۰.۱');
      expect(PersianFormat.digits(null), '');
      expect(PersianFormat.digits(42), '۴۲');
    });

    test('Persian / Arabic-Indic → Latin', () {
      expect(PersianFormat.toLatinDigits('۱۲۳'), '123');
      expect(PersianFormat.toLatinDigits('٤٥٦'), '456');
    });

    test('parseInt accepts mixed digits and separators', () {
      expect(PersianFormat.parseInt('۱۲٬۰۰۰'), 12000);
      expect(PersianFormat.parseInt('1,500'), 1500);
      expect(PersianFormat.parseInt(' ٣٠ '), 30);
      expect(PersianFormat.parseInt(''), isNull);
      expect(PersianFormat.parseInt('abc'), isNull);
    });
  });

  group('numbers and money', () {
    test('thousands separator is U+066C', () {
      expect(PersianFormat.thousandsSeparator, '\u066C');
      expect(PersianFormat.number(0), '۰');
      expect(PersianFormat.number(999), '۹۹۹');
      expect(PersianFormat.number(1000), '۱٬۰۰۰');
      expect(PersianFormat.number(1234567), '۱٬۲۳۴٬۵۶۷');
      expect(PersianFormat.number(-25000), '−۲۵٬۰۰۰');
      expect(PersianFormat.number(null), '—');
    });

    test('Toman', () {
      expect(PersianFormat.toman(12000), '۱۲٬۰۰۰ تومان');
      expect(PersianFormat.toman(0), '۰ تومان');
      expect(PersianFormat.toman(null), '—');
    });

    test('basis points as a Persian percentage', () {
      expect(PersianFormat.bps(1000), '۱۰٪');
      expect(PersianFormat.bps(250), '۲٫۵٪');
      expect(PersianFormat.bps(1234), '۱۲٫۳۴٪');
      expect(PersianFormat.bps(5), '۰٫۰۵٪');
      expect(PersianFormat.bps(0), '۰٪');
      expect(PersianFormat.bps(10000), '۱۰۰٪');
      expect(PersianFormat.bps(null), '—');
    });
  });

  group('Jalali dates in Asia/Tehran (UTC+03:30)', () {
    test('offset is applied before converting the calendar day', () {
      // 20:29Z = 23:59 Tehran on 7 Dec 2026 (16 Azar 1405).
      expect(
        PersianFormat.date(DateTime.utc(2026, 12, 7, 20, 29)),
        '۱۶ آذر ۱۴۰۵',
      );
      // 20:30Z = 00:00 Tehran on 8 Dec 2026 (17 Azar 1405).
      expect(
        PersianFormat.date(DateTime.utc(2026, 12, 7, 20, 30)),
        '۱۷ آذر ۱۴۰۵',
      );
    });

    test('dateTime shows Tehran wall-clock time', () {
      expect(
        PersianFormat.dateTime(DateTime.utc(2026, 12, 7, 10)),
        '۱۶ آذر ۱۴۰۵، ساعت ۱۳:۳۰',
      );
    });

    test('Nowruz boundary and short format', () {
      // 1405-01-01 = 21 March 2026; 20 March 20:30Z is already that day.
      expect(
        PersianFormat.shortDate(DateTime.utc(2026, 3, 20, 20, 30)),
        '۱۴۰۵/۰۱/۰۱',
      );
      expect(
        PersianFormat.shortDate(DateTime.utc(2026, 3, 20, 20, 29)),
        '۱۴۰۴/۱۲/۲۹',
      );
    });

    test('parseUtc and toTehran', () {
      final t = PersianFormat.parseUtc('2026-12-07T12:00:00Z')!;
      expect(t.isUtc, isTrue);
      final local = PersianFormat.toTehran(t);
      expect(local.hour, 15);
      expect(local.minute, 30);
      expect(PersianFormat.parseUtc(null), isNull);
      expect(PersianFormat.parseUtc('nope'), isNull);
      expect(PersianFormat.date(null), '—');
    });

    test('duration', () {
      expect(PersianFormat.duration(0), 'به پایان رسیده');
      expect(PersianFormat.duration(30), 'کمتر از یک دقیقه');
      expect(PersianFormat.duration(29 * 86400 + 3 * 3600), '۲۹ روز و ۳ ساعت');
      expect(PersianFormat.duration(3600 + 5 * 60), '۱ ساعت و ۵ دقیقه');
    });
  });
}
