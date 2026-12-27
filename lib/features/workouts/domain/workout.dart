import 'package:flutter/foundation.dart';

/// A set that was done.
@immutable
class WorkoutSet {
  const WorkoutSet({
    required this.exerciseId,
    required this.number,
    required this.reps,
    required this.weightKg,
  });

  /// Limits that the server also checks.
  static const maxNumber = 50;
  static const maxReps = 500;
  static const maxWeightKg = 1000.0;

  final String exerciseId;

  /// Position among the sets of the same exercise, from 1.
  final int number;

  /// Seconds when the exercise is measured in time.
  final int reps;

  /// Zero when only the body weight is used.
  final double weightKg;

  @override
  bool operator ==(Object other) =>
      other is WorkoutSet &&
      other.exerciseId == exerciseId &&
      other.number == number &&
      other.reps == reps &&
      other.weightKg == weightKg;

  @override
  int get hashCode => Object.hash(exerciseId, number, reps, weightKg);
}

/// The sets of an exercise in one workout.
typedef ExerciseSession = ({DateTime day, List<WorkoutSet> sets});

/// A visit to the gym, with every set done in it.
@immutable
class Workout {
  const Workout({
    required this.id,
    required this.routineId,
    required this.day,
    required this.startedAt,
    required this.finishedAt,
    required this.sets,
  });

  /// After this long it was surely forgotten, not still going on.
  static const _maxDuration = Duration(hours: 12);

  final String id;

  /// The routine it follows, which may no longer exist.
  final String? routineId;

  /// Date on the phone when it started, without time.
  final DateTime day;
  final DateTime startedAt;
  final DateTime? finishedAt;

  /// In order for each exercise.
  final List<WorkoutSet> sets;

  Duration? get duration => finishedAt?.difference(startedAt);

  bool isActive(DateTime now) =>
      finishedAt == null && now.difference(startedAt) < _maxDuration;

  bool isOn(DateTime date) =>
      day.year == date.year && day.month == date.month && day.day == date.day;

  List<WorkoutSet> setsOf(String exerciseId) => [
    for (final set in sets)
      if (set.exerciseId == exerciseId) set,
  ];
}
