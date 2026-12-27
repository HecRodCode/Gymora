import '../../../core/day.dart';
import '../../routines/domain/routine.dart';

/// The id of the routine of each weekday, from [DateTime.monday] on. Those that
/// are missing are for resting.
typedef WeekPlan = Map<int, String>;

const _trainingDays = {
  1: [DateTime.monday],
  2: [DateTime.monday, DateTime.thursday],
  3: [DateTime.monday, DateTime.wednesday, DateTime.friday],
  4: [DateTime.monday, DateTime.tuesday, DateTime.thursday, DateTime.friday],
};

/// The routines in order, with rest between them while there is room.
WeekPlan suggestedWeek(List<Routine> routines) {
  final days =
      _trainingDays[routines.length] ??
      [for (var day = DateTime.monday; day <= DateTime.sunday; day++) day];
  return {
    for (final (index, routine) in routines.take(days.length).indexed)
      days[index]: routine.id,
  };
}

/// What to do each day when [week] is repeated since [from]. Null is to rest.
Map<DateTime, String?> repeatWeek(
  WeekPlan week, {
  required DateTime from,
  required int weeks,
}) => {
  for (var i = 0; i < weeks * DateTime.daysPerWeek; i++)
    from.plusDays(i): week[from.plusDays(i).weekday],
};
