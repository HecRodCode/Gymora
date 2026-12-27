import 'dart:io';

import '../../../core/files/json_file.dart';

/// The weights that the user changed in a workout, before marking the
/// exercises.
class ChosenWeights {
  const ChosenWeights({this.workoutId, this.weights = const {}});

  factory ChosenWeights.fromJson(Map<String, Object?> json) => ChosenWeights(
    workoutId: json['workoutId']! as String,
    weights: {
      for (final MapEntry(key: id, value: kg)
          in (json['weights']! as Map<String, Object?>).entries)
        id: (kg! as num).toDouble(),
    },
  );

  final String? workoutId;

  /// In kilos, by exercise.
  final Map<String, double> weights;

  Map<String, double> of(String workoutId) =>
      workoutId == this.workoutId ? weights : const {};

  Map<String, Object?> toJson() => {'workoutId': workoutId, 'weights': weights};
}

/// Keeps the ones of the last workout in a small file, because Android may close
/// the app while the user trains.
class ChosenWeightsStore {
  ChosenWeightsStore(Directory storage)
    : _file = JsonFile(storage, 'chosen_weights.json');

  final JsonFile _file;

  ChosenWeights read() =>
      _file.read(ChosenWeights.fromJson) ?? const ChosenWeights();

  void write(ChosenWeights chosen) => _file.write(chosen.toJson());
}
