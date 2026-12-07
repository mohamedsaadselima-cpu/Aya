const String kArabicDigits = '٠١٢٣٤٥٦٧٨٩';
const String kThousands = '\u066C'; // ٬

/// Converts every latin digit in [s] to its Arabic-Indic form.
String arDigits(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = '0123456789'.indexOf(ch);
    b.write(i >= 0 ? kArabicDigits[i] : ch);
  }
  return b.toString();
}

/// 2400 -> ٢٬٤٠٠
String arNum(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(kThousands);
    b.write(s[i]);
  }
  return arDigits(b.toString());
}

const List<String> kWeekdays = [
  'الأحد',
  'الاتنين',
  'التلات',
  'الأربع',
  'الخميس',
  'الجمعة',
  'السبت',
];

const List<String> kMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String weekdayOf(DateTime d) => kWeekdays[d.weekday % 7];
String monthOf(DateTime d) => kMonths[d.month - 1];

/// "التلات ٨ ديسمبر"
String arDate(DateTime d) => '${weekdayOf(d)} ${arNum(d.day)} ${monthOf(d)}';

/// "٩:٠٠"
String arClock(int minutesFromMidnight) {
  final h24 = minutesFromMidnight ~/ 60;
  final m = minutesFromMidnight % 60;
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  return '${arNum(h12)}:${arNum(m).padLeft(2, '٠')}';
}

/// "ص" or "م"
String arMeridiem(int minutesFromMidnight) => minutesFromMidnight < 720 ? 'ص' : 'م';

/// "٩:٠٠ ص"
String arTime(int minutesFromMidnight) => '${arClock(minutesFromMidnight)} ${arMeridiem(minutesFromMidnight)}';

String arDuration(int hours) => '${arNum(hours)} ساعات';

String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
