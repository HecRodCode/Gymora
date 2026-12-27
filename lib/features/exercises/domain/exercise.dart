import 'equipment.dart';
import 'muscle.dart';

class Exercise {
  Exercise({
    required this.id,
    required this.name,
    required this.englishName,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.equipment,
    required this.steps,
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
  final List<String> mistakes;

  /// Asset paths, from the start of the movement to its end.
  final List<String> illustrations;

  /// Whether we wrote its guide in Spanish.
  final bool hasGuide;

  /// Measured in seconds instead of repetitions.
  final bool tracksTime;

  /// Repetitions count for each arm or leg.
  final bool perSide;

  late final String _searchText = _normalize('$name $englishName');

  bool matches({String query = '', MuscleGroup? group}) {
    if (group != null && !primaryMuscles.any((m) => m.group == group)) {
      return false;
    }
    return _normalize(query)
        .split(' ')
        .every((word) => _searchText.contains(word));
  }
}

const _plain = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  'ñ': 'n',
  '-': ' ',
};

/// Lets "extension triceps" find "Extensión de tríceps".
String _normalize(String text) => text
    .toLowerCase()
    .replaceAllMapped(RegExp('[áéíóúüñ-]'), (match) => _plain[match[0]]!)
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
