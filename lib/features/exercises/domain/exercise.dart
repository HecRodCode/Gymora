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
    this.position = const [],
    this.mistakes = const [],
    this.illustrations = const [],
    this.hasGuide = false,
    this.tracksTime = false,
    this.perSide = false,
  });

  final String id;

  /// In Spanish when the exercise [hasGuide], in English otherwise.
  final String name;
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

  /// Whether we wrote its guide in Spanish.
  final bool hasGuide;

  /// Measured in seconds instead of repetitions.
  final bool tracksTime;

  /// Repetitions count for each arm or leg.
  final bool perSide;
}
