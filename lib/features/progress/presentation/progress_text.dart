import 'package:intl/intl.dart';

import '../../../core/day.dart';
import '../../../core/weight_text.dart';
import '../../calendar/presentation/day_text.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/training_progress.dart';

final _short = DateFormat('d MMM', 'es');
final _long = DateFormat.MMMMd('es');

/// Such as "21 dic".
String shortDay(DateTime day) => _short.format(day);

/// Such as "Hoy" or "Lunes, 21 de diciembre", with the year if it was another.
String pastDayText(DateTime day, {required DateTime today}) =>
    switch (day.daysUntil(today)) {
      0 => 'Hoy',
      1 => 'Ayer',
      _ => '${dayTitle(day)}${_yearText(day, today)}',
    };

/// Such as "Esta semana" or "Semana del 14 de diciembre".
String weekText(DateTime monday, {required DateTime today}) =>
    monday == today.startOfWeek
    ? 'Esta semana'
    : 'Semana del ${_long.format(monday)}${_yearText(monday, today)}';

/// Such as "Subiste 5 kg desde el 3 de noviembre."
String changeText(
  double change, {
  required String Function(double amount) amountText,
  required DateTime since,
  required DateTime today,
}) {
  final day = '${_long.format(since)}${_yearText(since, today)}';
  if (change == 0) return 'Igual que el $day.';
  final verb = change > 0 ? 'Subiste' : 'Bajaste';
  return '$verb ${amountText(change.abs())} desde el $day.';
}

String kilosText(double kg) => '${weightText(kg)} kg';

/// Such as "72,4 kg". An average does not need more decimals.
String averageText(double kg) => kilosText(roundedAverage(kg));

double roundedAverage(double kg) => (kg * 10).roundToDouble() / 10;

/// Such as "42,5 kg", "12 repeticiones" or "45 segundos".
String amountText(
  ExerciseProgress progress,
  Exercise? exercise,
  double amount,
) {
  if (progress.usesWeight) return kilosText(amount);
  final count = amount.round();
  return switch ((exercise?.tracksTime ?? false, count == 1)) {
    (true, true) => '$count segundo',
    (true, false) => '$count segundos',
    (false, true) => '$count repetición',
    (false, false) => '$count repeticiones',
  };
}

String _yearText(DateTime day, DateTime today) =>
    day.year == today.year ? '' : ' de ${day.year}';
