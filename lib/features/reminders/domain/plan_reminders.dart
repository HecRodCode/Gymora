import 'dart:math' as math;

import '../../../core/day.dart';
import '../../photos/domain/progress_photo.dart';
import '../../progress/domain/body_weight.dart';
import '../../routines/domain/routine.dart';
import '../../workouts/domain/workout.dart';
import 'reminder.dart';
import 'reminder_settings.dart';

/// How far ahead they are planned. Opening the app plans more, so they stop by
/// themselves when it is not used anymore.
const reminderDays = 28;

/// The gym days that have to be known, to tell if the last weeks are empty.
const plannedDays = reminderDays + DateTime.daysPerWeek;

const beforeGym = 60;
const afterGym = 3 * 60;

/// "Today" would be wrong after midnight.
const _lastMinute = 23 * 60 + 30;
const _workoutLength = Duration(hours: 3);

/// A weight from the day before is still good.
const _daysOfWeight = 1;
const _daysForPhotos = 3;

/// What is left to remind from the start of today, in order. The ones that
/// went by today are included: they still make sense if the user has not
/// touched them. What was already done is not.
List<Reminder> planReminders({
  required DateTime now,
  required ReminderSettings settings,
  required List<Routine> routines,

  /// The id of the routine of each day, for the next [plannedDays].
  required Map<DateTime, String> planned,

  /// Newest first, at least the ones of today.
  required List<Workout> workouts,
  required List<BodyWeight> weights,

  /// Newest first.
  required List<PhotoMonth> photoMonths,
}) {
  final today = now.dateOnly;
  final days = [for (var i = 0; i < reminderDays; i++) today.plusDays(i)];
  final byId = {for (final routine in routines) routine.id: routine};
  final gymDays = {
    for (final MapEntry(key: day, value: id) in planned.entries) day: ?byId[id],
  };

  final reminders =
      [
        for (final day in days) ...[
          if (gymDays[day] case final routine?)
            ..._gymDay(day, routine, settings, [
              for (final workout in workouts)
                if (workout.isOn(day)) workout,
            ]),
          if (day.weekday == settings.weightWeekday &&
              !weights.any(
                (weight) =>
                    !weight.day.isAfter(day) &&
                    weight.day.daysUntil(day) <= _daysOfWeight,
              ))
            Reminder(
              ReminderKind.weight,
              at: day.atMinute(settings.weightMinute),
            ),
          if (day.weekday == DateTime.sunday &&
              routines.isNotEmpty &&
              ![for (var i = 1; i <= DateTime.daysPerWeek; i++) day.plusDays(i)]
                  .any(gymDays.containsKey))
            Reminder(
              ReminderKind.emptyWeek,
              at: day.atMinute(settings.weekMinute),
            ),
        ],
        for (final month in {days.first.startOfMonth, days.last.startOfMonth})
          ..._photosOf(month, photoMonths, settings),
      ].where(
        (reminder) =>
            settings.wants(reminder.kind) &&
            !reminder.at.isBefore(today) &&
            reminder.at.isBefore(today.plusDays(reminderDays)),
      );

  // Nothing else interrupts a workout.
  final active = workouts.where((workout) => workout.isActive(now)).firstOrNull;
  final end = active?.startedAt.add(_workoutLength);
  return [
    for (final reminder in reminders)
      if (end == null ||
          !reminder.at.isAfter(now) ||
          !reminder.at.isBefore(end))
        reminder,
  ]..sort((a, b) => a.at.compareTo(b.at));
}

Iterable<Reminder> _gymDay(
  DateTime day,
  Routine routine,
  ReminderSettings settings,
  List<Workout> workouts,
) sync* {
  if (workouts.any((workout) => workout.sets.isNotEmpty)) return;
  if (workouts.isEmpty && routine.exercises.isNotEmpty) {
    yield Reminder(
      ReminderKind.gym,
      at: day.atMinute(settings.gymMinute - beforeGym),
      routine: routine,
    );
  }
  // A workout may have started later than usual.
  final usual = day.atMinute(settings.gymMinute + afterGym);
  final latest = day.atMinute(_lastMinute);
  final end = workouts.firstOrNull?.startedAt.toLocal().add(_workoutLength);
  final at = end != null && end.isAfter(usual) ? end : usual;
  yield Reminder(
    ReminderKind.unrecorded,
    at: at.isAfter(latest) ? latest : at,
    routine: routine,
  );
}

Iterable<Reminder> _photosOf(
  DateTime month,
  List<PhotoMonth> months,
  ReminderSettings settings,
) sync* {
  final current = months.where((m) => m.month == month).firstOrNull;
  if (current != null && current.missing.isEmpty) return;

  final last =
      (current ?? months.where((m) => m.month.isBefore(month)).firstOrNull)
          ?.photos
          .values
          .map((photo) => photo.takenAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
  // The first ones are not reminded.
  if (last == null) return;
  final minute = settings.photosMinute ?? last.hour * 60 + last.minute;

  final day = month.plusDays(math.min(last.day, month.daysInMonth) - 1);
  if (current == null) {
    yield Reminder(ReminderKind.photos, at: day.atMinute(minute));
  }
  // They can only be taken in their month.
  final later = month.plusDays(
    math.min(day.day + _daysForPhotos, month.daysInMonth) - 1,
  );
  if (later.isAfter(day)) {
    yield Reminder(ReminderKind.missingPhotos, at: later.atMinute(minute));
  }
}
