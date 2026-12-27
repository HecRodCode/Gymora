import 'dart:convert';
import 'dart:io';

/// The exercises that the user chose to do with more weight, before marking
/// them.
class HeavierExercises {
  const HeavierExercises({this.workoutId, this.exerciseIds = const {}});

  final String? workoutId;
  final Set<String> exerciseIds;

  Set<String> of(String workoutId) =>
      workoutId == this.workoutId ? exerciseIds : const {};
}

/// Keeps the ones of the last workout in a small file, because Android may close
/// the app while the user trains.
class HeavierExercisesStore {
  HeavierExercisesStore(Directory storage)
    : _file = File('${storage.path}/heavier_exercises.json');

  final File _file;

  HeavierExercises read() {
    if (!_file.existsSync()) return const HeavierExercises();
    try {
      final json = jsonDecode(_file.readAsStringSync()) as Map<String, Object?>;
      return HeavierExercises(
        workoutId: json['workoutId']! as String,
        exerciseIds: {...(json['exerciseIds']! as List).cast<String>()},
      );
    } on Object {
      // Damaged, for example without space on the phone.
      return const HeavierExercises();
    }
  }

  void write(HeavierExercises heavier) => _file.writeAsStringSync(
    jsonEncode({
      'workoutId': heavier.workoutId,
      'exerciseIds': [...heavier.exerciseIds],
    }),
    flush: true,
  );
}
