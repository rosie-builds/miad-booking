/// Arabic formatting helpers. The UI is Arabic-first but always shows
/// Western (Latin) digits, as Mohamed asked for every app.
library;

const List<String> _months = [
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

/// Index 1..7 matches [DateTime.weekday] (1 = Monday).
const List<String> _weekdays = [
  '',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String monthName(int month) => _months[month - 1];

String weekdayName(int weekday) => _weekdays[weekday];

String two(int v) => v.toString().padLeft(2, '0');

/// `yyyy-MM-dd` — the key used to store a booking day.
String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

DateTime parseDay(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int minutesOfDay(DateTime d) => d.hour * 60 + d.minute;

/// 10:30 ص / 4:05 م
String timeLabel(int minutes) {
  final h24 = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  final suffix = h24 < 12 ? 'ص' : 'م';
  var h = h24 % 12;
  if (h == 0) h = 12;
  // Non-breaking space keeps "12:45 م" together when a line wraps.
  return '$h:${two(m)}\u00A0$suffix';
}

/// "9:00 ص – 5:00 م" with a non-breaking space inside each time, so the pair
/// never breaks across lines and bidi keeps the reading order.
String timeRange(int startMin, int endMin) =>
    '${timeLabel(startMin)} \u2013 ${timeLabel(endMin)}';

/// Marks a value that must stay left-to-right (phone numbers, codes) so bidi
/// does not shuffle its groups.
String ltr(String value) => '\u202A$value\u202C';

/// السبت 13 ديسمبر
String fullDate(DateTime d) =>
    '${weekdayName(d.weekday)} ${d.day} ${monthName(d.month)}';

/// 13 ديسمبر
String shortDate(DateTime d) => '${d.day} ${monthName(d.month)}';

/// اليوم / غدًا / السبت 13 ديسمبر
String relativeDate(DateTime day, DateTime now) {
  final diff = dateOnly(day).difference(dateOnly(now)).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'غدًا';
  if (diff == 2) return 'بعد غد';
  return fullDate(day);
}

/// 150 ج.م — EGP with Western digits, no decimals.
String egp(num value) {
  final rounded = value.round();
  final digits = rounded.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write(',');
  }
  return '$buffer ج.م';
}

/// "١٢٣"? no — always Latin digits, including durations.
String durationLabel(int minutes) {
  if (minutes < 60) return '$minutes دقيقة';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (m == 0) return h == 1 ? 'ساعة' : '$h ساعة';
  return '$h ساعة و$m دقيقة';
}

String countLabel(int count, String single, String few, String many) {
  if (count == 1) return single;
  if (count >= 2 && count <= 10) return '$count $few';
  return '$count $many';
}

/// Time left until a booking, in words: "بعد 3 أيام", "بعد 5 ساعات".
String untilLabel(DateTime target, DateTime now) {
  final diff = target.difference(now);
  if (diff.isNegative) return 'انتهى';
  if (diff.inMinutes < 60) return 'بعد ${diff.inMinutes} دقيقة';
  if (diff.inHours < 24) return 'بعد ${diff.inHours} ساعة';
  final days = diff.inDays;
  if (days == 1) return 'بعد يوم';
  return 'بعد $days أيام';
}
