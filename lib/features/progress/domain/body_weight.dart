import 'package:flutter/foundation.dart';

import '../../../core/day.dart';

/// What the user weighed on a day.
@immutable
class BodyWeight {
  const BodyWeight({required this.day, required this.kg});

  /// Limits that the server also checks.
  static const minKg = 20.0;
  static const maxKg = 400.0;

  final DateTime day;
  final double kg;

  @override
  bool operator ==(Object other) =>
      other is BodyWeight && other.day == day && other.kg == kg;

  @override
  int get hashCode => Object.hash(day, kg);
}

/// The average of each week that has some weight, oldest first. It hides the
/// ups and downs from one day to another.
List<BodyWeight> weeklyAverages(List<BodyWeight> weights) {
  final weeks = <DateTime, List<double>>{};
  for (final BodyWeight(:day, :kg) in weights) {
    (weeks[day.startOfWeek] ??= []).add(kg);
  }
  return [
    for (final MapEntry(key: monday, value: kgs) in weeks.entries)
      BodyWeight(day: monday, kg: kgs.reduce((a, b) => a + b) / kgs.length),
  ]..sort((a, b) => a.day.compareTo(b.day));
}
