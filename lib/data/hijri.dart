import 'dart:convert';
import 'dart:io';

/// Hijri date on the Umm al-Qura calendar (the official calendar of Saudi Arabia).
///
/// Month lengths are bundled, so the calendar works with no network at all.
/// Table source: the Umm al-Qura month table (ummalqura data, 1356-1500 AH, as
/// published in the `hijridate`/`ummalqura` datasets), restricted here to
/// 1400-1500 AH (1979-11 .. 2077-11). Each year is a 12-bit mask: bit i set
/// means month i+1 has 30 days, otherwise 29. 1 Muharram 1400 = 1979-11-20.
class HijriDate implements Comparable<HijriDate> {
  final int y, m, d;
  const HijriDate(this.y, this.m, this.d);

  static const int firstYear = 1400, lastYear = 1500;

  /// 1 Muharram 1400 AH
  static const int _ey = 1979, _em = 11, _ed = 20;

  static const List<int> _masks = <int>[
  3403, 1322, 2647, 1198, 2422, 1388, 2901, 2730, 2645, 1197, 2397, 730,
  1497, 3506, 2980, 2890, 2645, 693, 1397, 2922, 3026, 3012, 2953, 2709,
  1325, 1453, 2922, 1748, 3529, 3474, 2726, 2390, 686, 1389, 874, 2901,
  2730, 2381, 1181, 2397, 698, 1461, 1450, 3413, 2714, 2350, 622, 1373,
  2778, 1748, 1701, 1355, 2711, 1358, 2734, 1452, 2985, 3474, 2853, 1611,
  3243, 1370, 2901, 1746, 3749, 3658, 2709, 1325, 2733, 876, 1881, 1746,
  1685, 1325, 2651, 1210, 2490, 948, 2921, 2898, 2726, 1206, 2413, 748,
  1753, 3762, 3412, 3370, 2646, 1198, 2413, 3434, 2900, 2857, 2707, 1323,
  2647, 1334, 2741, 1706, 3731,
  ];

  static const List<String> months = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
  ];
  static const List<String> weekdays = [
    'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت',
  ];

  static int _days(int y, int m, int d) =>
      DateTime.utc(y, m, d).difference(DateTime.utc(_ey, _em, _ed)).inDays;

  static int monthLength(int y, int m) {
    if (y < firstYear || y > lastYear || m < 1 || m > 12) return 29;
    return ((_masks[y - firstYear] >> (m - 1)) & 1) == 1 ? 30 : 29;
  }

  static int yearLength(int y) {
    var n = 0;
    for (var m = 1; m <= 12; m++) {
      n += monthLength(y, m);
    }
    return n;
  }

  /// Gregorian -> Hijri. Dates outside the bundled range clamp to its edges.
  factory HijriDate.fromGregorian(DateTime g) {
    var n = _days(g.year, g.month, g.day);
    var y = firstYear;
    while (y < lastYear && n >= yearLength(y)) {
      n -= yearLength(y);
      y++;
    }
    if (n < 0) return HijriDate(firstYear, 1, 1);
    if (n >= yearLength(lastYear)) return HijriDate(lastYear, 12, monthLength(lastYear, 12));
    var m = 1;
    while (m < 12 && n >= monthLength(y, m)) {
      n -= monthLength(y, m);
      m++;
    }
    return HijriDate(y, m, n + 1);
  }

  factory HijriDate.today() => HijriDate.fromGregorian(DateTime.now());

  /// Hijri -> Gregorian date (midnight, UTC-based day arithmetic).
  DateTime get gregorian {
    var n = 0;
    for (var yy = firstYear; yy < y; yy++) {
      n += yearLength(yy);
    }
    for (var mm = 1; mm < m; mm++) {
      n += monthLength(y, mm);
    }
    n += d - 1;
    return DateTime.utc(_ey, _em, _ed).add(Duration(days: n));
  }

  int get length => monthLength(y, m);

  /// 0 = Sunday .. 6 = Saturday
  int get weekdayIndex => gregorian.weekday % 7;

  String get weekdayName => weekdays[weekdayIndex];

  bool get valid =>
      y >= firstYear && y <= lastYear && m >= 1 && m <= 12 && d >= 1 && d <= monthLength(y, m);

  HijriDate addMonths(int delta) {
    var mm = m + delta, yy = y;
    while (mm > 12) {
      mm -= 12;
      yy++;
    }
    while (mm < 1) {
      mm += 12;
      yy--;
    }
    if (yy < firstYear || yy > lastYear) return this;
    final dd = d > monthLength(yy, mm) ? monthLength(yy, mm) : d;
    return HijriDate(yy, mm, dd);
  }

  static HijriDate? parse(String s) {
    final p = s.split('-');
    if (p.length != 3) return null;
    final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    final h = HijriDate(y, m, d);
    return h.valid ? h : null;
  }

  String get key => '$y-$m-$d';
  String get monthName => months[m - 1];

  @override
  int compareTo(HijriDate o) =>
      y != o.y ? y.compareTo(o.y) : (m != o.m ? m.compareTo(o.m) : d.compareTo(o.d));

  @override
  bool operator ==(Object o) => o is HijriDate && o.y == y && o.m == m && o.d == d;

  @override
  int get hashCode => y * 10000 + m * 100 + d;

  @override
  String toString() => key;
}

/// Islamic occasions fixed on the Hijri calendar.
const Map<String, String> kOccasions = {
  '1-1': 'رأس السنة الهجرية',
  '1-10': 'يوم عاشوراء',
  '3-12': 'المولد النبوي',
  '7-27': 'الإسراء والمعراج',
  '9-1': 'أول رمضان',
  '9-27': 'ليلة القدر (المرجّحة)',
  '10-1': 'عيد الفطر',
  '10-2': 'عيد الفطر · ثاني أيام العيد',
  '10-3': 'عيد الفطر · ثالث أيام العيد',
  '12-9': 'يوم عرفة',
  '12-10': 'عيد الأضحى',
  '12-11': 'أيام التشريق',
  '12-12': 'أيام التشريق',
  '12-13': 'أيام التشريق',
};

String? occasionOf(HijriDate h) => kOccasions['${h.m}-${h.d}'];

/// Optional cross-check against an online Umm al-Qura service.
/// The calendar above already works fully offline; this only reports whether an
/// online calendar agrees with the bundled table. Returns null with no connection.
Future<HijriDate?> onlineHijriToday() async {
  try {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    final req = await c.getUrl(Uri.parse('https://api.aladhan.com/v1/gToH'));
    final res = await req.close().timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;
    final body = await utf8.decoder.bind(res).join();
    final j = jsonDecode(body) as Map<String, dynamic>;
    final h = (j['data'] as Map<String, dynamic>)['hijri'] as Map<String, dynamic>;
    return HijriDate(
      int.parse('${h['year']}'.split(' ').first),
      (h['month'] as Map<String, dynamic>)['number'] as int,
      int.parse('${h['day']}'),
    );
  } catch (_) {
    return null;
  }
}
