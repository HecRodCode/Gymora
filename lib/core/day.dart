/// Days are the ones on the phone, at midnight.
extension Day on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  /// Safe when the clocks change, unlike adding 24 hours.
  DateTime plusDays(int days) => DateTime(year, month, day + days);

  /// Its Monday.
  DateTime get startOfWeek => plusDays(DateTime.monday - weekday);

  DateTime get startOfMonth => DateTime(year, month);

  /// How many days its month has.
  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// A time of this day, in minutes since midnight. Negative ones are the day
  /// before.
  DateTime atMinute(int minute) => DateTime(year, month, day, 0, minute);

  int daysUntil(DateTime other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;
}

/// The day as it is saved in the database, like `2026-12-28`.
String dayKey(DateTime day) => day.toIso8601String().substring(0, 10);
