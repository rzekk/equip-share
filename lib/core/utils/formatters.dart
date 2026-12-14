/// Форматування дат і часу без залежності від пакета intl.
abstract final class Fmt {
  static const List<String> months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const List<String> weekdaysShort = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
  static const List<String> weekdaysAbbr = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// «September 26, 2026».
  static String date(DateTime d) => '${months[d.month - 1]} ${d.day}, ${d.year}';

  /// «Sep 26».
  static String dateShort(DateTime d) =>
      '${months[d.month - 1].substring(0, 3)} ${d.day}';

  /// «Sat, Sep 26».
  static String dateWithWeekday(DateTime d) =>
      '${weekdaysAbbr[d.weekday - 1]}, ${dateShort(d)}';

  /// «09:30 AM».
  static String time(DateTime d) => minutes(d.hour * 60 + d.minute);

  /// Хвилини від півночі → «09:30 AM».
  static String minutes(int total) {
    final h24 = total ~/ 60;
    final m = total % 60;
    final period = h24 >= 12 ? 'PM' : 'AM';
    var h = h24 % 12;
    if (h == 0) h = 12;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  /// «09:30 AM - 11:30 AM».
  static String timeRange(DateTime start, DateTime end) =>
      '${time(start)} - ${time(end)}';

  /// «2 Hours», «1.5 Hours», «45 Min».
  static String duration(Duration d) {
    final mins = d.inMinutes;
    if (mins < 60) return '$mins Min';
    final hours = mins / 60;
    final text = hours == hours.roundToDouble()
        ? hours.toStringAsFixed(0)
        : hours.toStringAsFixed(1);
    return hours == 1 ? '1 Hour' : '$text Hours';
  }
}

/// Початок доби (00:00) для порівняння дат.
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Понеділок тижня, до якого належить [d].
DateTime startOfWeek(DateTime d) =>
    dayOnly(d).subtract(Duration(days: d.weekday - 1));
