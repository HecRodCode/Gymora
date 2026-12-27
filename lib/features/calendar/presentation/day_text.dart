import 'package:intl/intl.dart';

import '../../../core/day.dart';

const _locale = 'es';

String _capitalized(String text) => toBeginningOfSentenceCase(text, _locale);

/// Such as "Lunes, 28 de diciembre".
String dayTitle(DateTime day) =>
    _capitalized(DateFormat.MMMMEEEEd(_locale).format(day));

/// Such as "Diciembre de 2026".
String monthTitle(DateTime month) =>
    _capitalized(DateFormat.yMMMM(_locale).format(month));

/// Such as "Lunes".
String weekdayTitle(int weekday) =>
    _capitalized(DateFormat.EEEE(_locale).format(_dayWith(weekday)));

/// Such as "L".
String weekdayLetter(int weekday) =>
    DateFormat('EEEEE', _locale).format(_dayWith(weekday)).toUpperCase();

/// Such as "mañana", "el lunes" or "el 12 de enero".
String upcomingText(DateTime day, {required DateTime today}) =>
    switch (today.daysUntil(day)) {
      1 => 'mañana',
      < DateTime.daysPerWeek => 'el ${DateFormat.EEEE(_locale).format(day)}',
      _ => 'el ${DateFormat.MMMMd(_locale).format(day)}',
    };

// The first day of 2024 was a Monday.
DateTime _dayWith(int weekday) => DateTime(2024, 1, weekday);
