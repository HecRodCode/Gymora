import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/features/photos/domain/progress_photo.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/reminders/domain/plan_reminders.dart';
import 'package:gymora/features/reminders/domain/reminder.dart';
import 'package:gymora/features/reminders/domain/reminder_settings.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/workouts/domain/workout.dart';

final _chest = Routine(
  name: 'Pecho y tríceps',
  exercises: [
    RoutineExercise(exerciseId: 'Barbell_Bench_Press', sets: 4, reps: 8),
  ],
);

void main() {
  final monday = DateTime(2026, 12, 28);
  final early = DateTime(2026, 12, 28, 5);

  List<Reminder> plan({
    DateTime? now,
    ReminderSettings settings = const ReminderSettings(isOn: true),
    List<Routine>? routines,
    Map<DateTime, String>? planned,
    List<Workout> workouts = const [],
    List<BodyWeight> weights = const [],
    List<ProgressPhoto> photos = const [],
  }) => planReminders(
    now: now ?? early,
    settings: settings,
    routines: routines ?? [_chest],
    planned: planned ?? const {},
    workouts: workouts,
    weights: weights,
    photoMonths: photoMonths(photos),
  );

  /// When each one of a kind arrives.
  List<DateTime> times(List<Reminder> reminders, ReminderKind kind) => [
    for (final reminder in reminders)
      if (reminder.kind == kind) reminder.at,
  ];

  Workout workout({
    DateTime? startedAt,
    DateTime? finishedAt,
    bool hasSets = true,
  }) => Workout(
    id: 'workout',
    routineId: _chest.id,
    day: (startedAt ?? early).dateOnly,
    startedAt: startedAt ?? early,
    finishedAt: finishedAt,
    sets: [
      if (hasSets)
        const WorkoutSet(
          exerciseId: 'Barbell_Bench_Press',
          number: 1,
          reps: 8,
          weightKg: 40,
        ),
    ],
  );

  List<ProgressPhoto> photosOn(
    DateTime at, [
    List<PhotoPose> poses = PhotoPose.values,
  ]) => [
    for (final pose in poses)
      ProgressPhoto(id: '$at$pose', pose: pose, takenAt: at),
  ];

  group('gym day', () {
    test('comes before going, and again if nothing was marked', () {
      final reminders = plan(planned: {monday: _chest.id});
      expect(times(reminders, ReminderKind.gym), [DateTime(2026, 12, 28, 6)]);
      expect(times(reminders, ReminderKind.unrecorded), [
        DateTime(2026, 12, 28, 10),
      ]);
      expect(reminders.first.routine, _chest);
    });

    test('follows the time of the user, always on the same day', () {
      final reminders = plan(
        planned: {monday: _chest.id},
        settings: const ReminderSettings(isOn: true, gymMinute: 21 * 60 + 15),
      );
      expect(times(reminders, ReminderKind.gym), [
        DateTime(2026, 12, 28, 20, 15),
      ]);
      expect(times(reminders, ReminderKind.unrecorded), [
        DateTime(2026, 12, 28, 23, 30),
      ]);
    });

    test('says nothing when it is already done', () {
      final reminders = plan(
        planned: {monday: _chest.id, monday.plusDays(1): _chest.id},
        workouts: [workout(finishedAt: DateTime(2026, 12, 28, 5, 50))],
      );
      expect(times(reminders, ReminderKind.gym), [DateTime(2026, 12, 29, 6)]);
      expect(times(reminders, ReminderKind.unrecorded), [
        DateTime(2026, 12, 29, 10),
      ]);
    });

    test('waits for a workout that started late and has no sets yet', () {
      final reminders = plan(
        now: DateTime(2026, 12, 28, 8, 40),
        planned: {monday: _chest.id},
        workouts: [
          workout(startedAt: DateTime(2026, 12, 28, 8, 30), hasSets: false),
        ],
      );
      expect(times(reminders, ReminderKind.gym), isEmpty);
      expect(times(reminders, ReminderKind.unrecorded), [
        DateTime(2026, 12, 28, 11, 30),
      ]);
    });

    test('ignores routines that were deleted', () {
      final reminders = plan(planned: {monday: 'deleted'});
      expect(times(reminders, ReminderKind.gym), isEmpty);
    });

    test('goes on for four weeks', () {
      final reminders = plan(
        planned: {
          for (var i = 0; i < plannedDays; i++) monday.plusDays(i): _chest.id,
        },
      );
      expect(times(reminders, ReminderKind.gym), hasLength(28));
      expect(times(reminders, ReminderKind.emptyWeek), isEmpty);
    });
  });

  group('weight', () {
    test('comes every week', () {
      expect(times(plan(), ReminderKind.weight), [
        DateTime(2027, 1, 2, 8),
        DateTime(2027, 1, 9, 8),
        DateTime(2027, 1, 16, 8),
        DateTime(2027, 1, 23, 8),
      ]);
    });

    test('is not needed when it was just saved', () {
      final saturday = DateTime(2027, 1, 2);
      for (final (day, isNeeded) in [
        (saturday, false),
        (saturday.plusDays(-1), false),
        (saturday.plusDays(-2), true),
      ]) {
        final reminders = plan(
          now: DateTime(2027, 1, 2, 7),
          weights: [BodyWeight(day: day, kg: 70)],
        );
        expect(
          times(
            reminders,
            ReminderKind.weight,
          ).contains(DateTime(2027, 1, 2, 8)),
          isNeeded,
          reason: '$day',
        );
      }
    });

    test('does not interrupt a workout', () {
      final started = DateTime(2027, 1, 2, 7);
      List<DateTime> at({DateTime? finishedAt}) => times(
        plan(
          now: DateTime(2027, 1, 2, 7, 30),
          workouts: [workout(startedAt: started, finishedAt: finishedAt)],
        ),
        ReminderKind.weight,
      );
      expect(at().first, DateTime(2027, 1, 9, 8));
      expect(
        at(finishedAt: DateTime(2027, 1, 2, 7, 25)).first,
        DateTime(2027, 1, 2, 8),
      );
    });
  });

  group('photos', () {
    test('come a month later at the same time, and once more', () {
      final reminders = plan(photos: photosOn(DateTime(2026, 12, 20, 7, 10)));
      expect(times(reminders, ReminderKind.photos), [
        DateTime(2027, 1, 20, 7, 10),
      ]);
      expect(times(reminders, ReminderKind.missingPhotos), [
        DateTime(2027, 1, 23, 7, 10),
      ]);
    });

    test('are only asked again for the ones that are missing', () {
      final december = photosOn(DateTime(2026, 12, 20, 7));
      final now = DateTime(2027, 1, 20, 12);
      final some = plan(
        now: now,
        photos: [
          ...photosOn(DateTime(2027, 1, 20, 9), [PhotoPose.front]),
          ...december,
        ],
      );
      expect(times(some, ReminderKind.photos), isEmpty);
      expect(times(some, ReminderKind.missingPhotos), [
        DateTime(2027, 1, 23, 9),
      ]);

      final all = plan(
        now: now,
        photos: [...photosOn(DateTime(2027, 1, 20, 9)), ...december],
      );
      expect(times(all, ReminderKind.missingPhotos), isEmpty);
    });

    test('stay in their month, because that is when they can be taken', () {
      final reminders = plan(
        now: DateTime(2027, 2, 10),
        photos: photosOn(DateTime(2027, 1, 27, 7)),
      );
      expect(times(reminders, ReminderKind.photos), [DateTime(2027, 2, 27, 7)]);
      expect(times(reminders, ReminderKind.missingPhotos), [
        DateTime(2027, 2, 28, 7),
      ]);

      final last = plan(
        now: DateTime(2027, 2, 10),
        photos: photosOn(DateTime(2027, 1, 31, 7)),
      );
      expect(times(last, ReminderKind.photos), [DateTime(2027, 2, 28, 7)]);
      expect(times(last, ReminderKind.missingPhotos), isEmpty);
    });

    test('come again after a month without them, but not before the first', () {
      final reminders = plan(photos: photosOn(DateTime(2026, 10, 15, 7)));
      expect(times(reminders, ReminderKind.photos), [DateTime(2027, 1, 15, 7)]);
      expect(times(plan(), ReminderKind.photos), isEmpty);
    });

    test('can have their own time', () {
      final reminders = plan(
        settings: const ReminderSettings(isOn: true, photosMinute: 9 * 60),
        photos: photosOn(DateTime(2026, 12, 20, 7, 10)),
      );
      expect(times(reminders, ReminderKind.photos), [DateTime(2027, 1, 20, 9)]);
    });
  });

  group('empty week', () {
    test('comes on Sunday when the next one has nothing', () {
      final reminders = plan(
        planned: {
          DateTime(2027, 1, 4): _chest.id,
          DateTime(2027, 1, 17): _chest.id,
        },
      );
      expect(times(reminders, ReminderKind.emptyWeek), [
        DateTime(2027, 1, 17, 18),
        DateTime(2027, 1, 24, 18),
      ]);
    });

    test('needs routines to plan', () {
      expect(times(plan(routines: []), ReminderKind.emptyWeek), isEmpty);
    });
  });

  test('keeps the ones of earlier today, not those of yesterday', () {
    final reminders = plan(
      now: DateTime(2026, 12, 29, 8),
      planned: {monday: _chest.id, monday.plusDays(1): _chest.id},
    );
    expect(times(reminders, ReminderKind.gym), [DateTime(2026, 12, 29, 6)]);
  });

  test('only the ones that are wanted', () {
    final planned = {monday: _chest.id};
    for (final settings in const [
      ReminderSettings(),
      ReminderSettings(isOn: false),
    ]) {
      expect(plan(planned: planned, settings: settings), isEmpty);
    }
    final reminders = plan(
      planned: planned,
      settings: const ReminderSettings(
        isOn: true,
        off: {ReminderKind.gym, ReminderKind.weight, ReminderKind.emptyWeek},
      ),
    );
    expect([for (final one in reminders) one.kind], [ReminderKind.unrecorded]);
  });
}
