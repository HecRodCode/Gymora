import '../../routines/domain/routine.dart';

enum ReminderKind {
  /// Before going to the gym.
  gym,

  /// The gym day went by and nothing was marked.
  unrecorded,
  weight,

  /// The photos of the month.
  photos,

  /// Some days later, when they are still missing.
  missingPhotos,

  /// Nothing is planned for the next week.
  emptyWeek,
}

/// Something to tell the user at some moment.
class Reminder {
  const Reminder(this.kind, {required this.at, this.routine});

  final ReminderKind kind;
  final DateTime at;

  /// The one of that day, for [ReminderKind.gym] and [ReminderKind.unrecorded].
  final Routine? routine;
}
