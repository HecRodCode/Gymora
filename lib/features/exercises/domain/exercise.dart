import 'equipment.dart';
import 'muscle.dart';
import 'position_cue.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.englishName,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.equipment,
    required this.steps,
    required this.position,
    required this.mistakes,
    required this.illustrations,
    this.tracksTime = false,
    this.perSide = false,
    this.isAssisted = false,
  });

  final String id;

  final String name;

  /// Only used to search.
  final String englishName;
  final List<Muscle> primaryMuscles;
  final List<Muscle> secondaryMuscles;
  final Equipment equipment;
  final List<String> steps;

  /// The same as [steps], but to look at instead of reading.
  final List<PositionCue> position;
  final List<String> mistakes;

  /// Asset paths, from the start of the movement to its end.
  final List<String> illustrations;

  /// Measured in seconds instead of repetitions.
  final bool tracksTime;

  /// Repetitions count for each arm or leg.
  final bool perSide;

  /// The weight of the machine helps, so that less is harder.
  final bool isAssisted;
}
