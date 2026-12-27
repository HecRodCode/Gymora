import 'routine.dart';

/// A plan of four days a week for someone who is starting, to use as it is or
/// to edit. Every call creates new routines.
List<Routine> createStarterPlan() => [
  for (final (name, exercises) in _days)
    Routine(
      name: name,
      exercises: [
        for (final (id, sets, reps) in exercises)
          RoutineExercise(exerciseId: id, sets: sets, reps: reps),
      ],
    ),
];

const _days = [
  (
    'Pecho y tríceps',
    [
      ('Barbell_Bench_Press_-_Medium_Grip', 4, 8),
      ('Incline_Dumbbell_Press', 3, 10),
      ('Butterfly', 3, 12),
      ('Dips_-_Triceps_Version', 3, 8),
      ('Triceps_Pushdown', 3, 12),
      ('Standing_Dumbbell_Triceps_Extension', 2, 12),
    ],
  ),
  (
    'Cuádriceps y abdomen',
    [
      ('Barbell_Squat', 4, 8),
      ('Leg_Press', 3, 10),
      ('Leg_Extensions', 3, 12),
      ('Seated_Leg_Curl', 3, 12),
      ('Standing_Calf_Raises', 4, 12),
      ('Plank', 3, 30),
    ],
  ),
  (
    'Espalda y bíceps',
    [
      ('Wide-Grip_Lat_Pulldown', 4, 10),
      ('Seated_Cable_Rows', 3, 10),
      ('One-Arm_Dumbbell_Row', 3, 10),
      ('Face_Pull', 3, 15),
      ('Barbell_Curl', 3, 10),
      ('Hammer_Curls', 3, 12),
    ],
  ),
  (
    'Glúteo, femoral y hombro',
    [
      ('Romanian_Deadlift', 4, 8),
      ('Barbell_Hip_Thrust', 3, 10),
      ('Split_Squat_with_Dumbbells', 3, 10),
      ('Dumbbell_Shoulder_Press', 3, 10),
      ('Side_Lateral_Raise', 3, 15),
      ('Seated_Calf_Raise', 3, 15),
    ],
  ),
];
