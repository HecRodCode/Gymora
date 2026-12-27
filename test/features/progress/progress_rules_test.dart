import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/progress/domain/training_progress.dart';
import 'package:gymora/features/progress/presentation/progress_text.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../support/pump_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  Workout workout(
    DateTime day, [
    Map<String, List<(int reps, double kg)>> exercises = const {},
  ]) => Workout(
    id: '$day',
    routineId: null,
    day: day,
    startedAt: day,
    finishedAt: day,
    sets: [
      for (final MapEntry(key: id, value: sets) in exercises.entries)
        for (final (index, (reps, kg)) in sets.indexed)
          WorkoutSet(
            exerciseId: id,
            number: index + 1,
            reps: reps,
            weightKg: kg,
          ),
    ],
  );
  const done = {
    'Plank': [(30, 0.0)],
  };

  group('weekly averages', () {
    test('join the weights from Monday to Sunday', () {
      expect(
        weeklyAverages([
          BodyWeight(day: DateTime(2026, 12, 28), kg: 70),
          BodyWeight(day: DateTime(2026, 12, 27), kg: 71),
          BodyWeight(day: DateTime(2026, 12, 21), kg: 73),
          BodyWeight(day: DateTime(2026, 12, 8), kg: 74),
        ]),
        [
          BodyWeight(day: DateTime(2026, 12, 7), kg: 74),
          BodyWeight(day: DateTime(2026, 12, 21), kg: 72),
          BodyWeight(day: DateTime(2026, 12, 28), kg: 70),
        ],
      );
    });

    test('do not break when a year ends', () {
      expect(
        weeklyAverages([
          BodyWeight(day: DateTime(2027), kg: 70),
          BodyWeight(day: DateTime(2026, 12, 31), kg: 72),
        ]),
        [BodyWeight(day: DateTime(2026, 12, 28), kg: 71)],
      );
    });
  });

  group('trained weeks', () {
    final today = DateTime(2026, 12, 27);

    test('count each day once and skip the empty workouts', () {
      final weeks = trainedWeeks([
        workout(DateTime(2026, 12, 21), done),
        workout(DateTime(2026, 12, 21), done),
        workout(DateTime(2026, 12, 27), done),
        workout(DateTime(2026, 12, 26)),
        workout(DateTime(2026, 12, 9), done),
      ], today: today);
      expect(weeks, [
        (monday: DateTime(2026, 11, 30), days: 0),
        (monday: DateTime(2026, 12, 7), days: 1),
        (monday: DateTime(2026, 12, 14), days: 0),
        (monday: DateTime(2026, 12, 21), days: 2),
      ]);
    });

    test('start with the first workout, up to a limit', () {
      List<TrainedWeek> since(DateTime day) =>
          trainedWeeks([workout(day, done)], today: today);
      expect(since(DateTime(2026, 11, 18)), hasLength(6));
      expect(since(DateTime(2026, 3)), hasLength(8));
      expect(trainedWeeks([workout(today)], today: today), isEmpty);
    });
  });

  group('exercise progress', () {
    ExerciseProgress of(String id, List<List<(int, double)>> sessions) =>
        exerciseProgress([
          for (final (index, sets) in sessions.indexed)
            workout(DateTime(2026, 12, index + 1), {id: sets}),
        ], testCatalog).single;
    List<double> amounts(ExerciseProgress progress) =>
        progress.sessions.map(progress.bestOf).toList();

    test('goes by the heaviest set', () {
      final squat = of('Barbell_Squat', [
        [(8, 40), (8, 40)],
        [(8, 40), (6, 45)],
      ]);
      expect(squat.sessions.first.day, DateTime(2026, 12));
      expect(amounts(squat), [40, 45]);
    });

    test('goes by the time or the repetitions without weight', () {
      final plank = of('Plank', [
        [(30, 0), (25, 0)],
        [(45, 0)],
      ]);
      expect(plank.usesWeight, isFalse);
      expect(amounts(plank), [30, 45]);
    });

    test('goes by the least help on an assisted machine', () {
      final dips = of('Dips_-_Triceps_Version', [
        [(8, 30), (8, 25)],
      ]);
      expect(dips.isAssisted, isTrue);
      expect(amounts(dips), [25]);
    });

    test('puts the most recent exercises first, by name', () {
      final all = exerciseProgress([
        workout(DateTime(2026, 12, 2), done),
        workout(DateTime(2026, 12, 9), {
          'Barbell_Squat': [(8, 40)],
          'Barbell_Curl': [(8, 20)],
        }),
        workout(DateTime(2026, 12, 8), done),
      ], testCatalog);
      expect(all.map((p) => (p.exerciseId, p.sessions.length)), [
        ('Barbell_Curl', 1),
        ('Barbell_Squat', 1),
        ('Plank', 2),
      ]);
    });
  });

  test('says how something changed', () {
    String say(double change, DateTime since) => changeText(
      change,
      amountText: kilosText,
      since: since,
      today: DateTime(2026, 12, 27),
    );
    expect(
      say(5, DateTime(2026, 11, 3)),
      'Subiste 5 kg desde el 3 de noviembre.',
    );
    expect(
      say(-1.2, DateTime(2025, 11, 3)),
      'Bajaste 1,2 kg desde el 3 de noviembre de 2025.',
    );
    expect(say(0, DateTime(2026, 11, 3)), 'Igual que el 3 de noviembre.');
  });
}
