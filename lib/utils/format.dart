/// Small helpers to show dates and money the same way everywhere.
class Format {
  Format._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// e.g. "Fri, 2 Jan 2027"
  static String date(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

  /// e.g. "2 Jan" (or "2 Jan 2027" if not this year)
  static String shortDate(DateTime d) {
    final sameYear = d.year == DateTime.now().year;
    return sameYear
        ? '${d.day} ${_months[d.month - 1]}'
        : '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// e.g. "2 Jan – 5 Jan", or a single date if they're the same day
  static String dateRange(DateTime start, DateTime end) =>
      start == end ? shortDate(start) : '${shortDate(start)} – ${shortDate(end)}';

  /// Date in the format the database expects: "2027-01-02"
  static String isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// e.g. "RM 30" or "RM 32.50"
  static String money(double amount) {
    final text = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return 'RM $text';
  }

  /// Weekday key used in sitter_profiles.available_days ('mon'…'sun')
  static String weekdayKey(DateTime d) =>
      const ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'][d.weekday - 1];
}
