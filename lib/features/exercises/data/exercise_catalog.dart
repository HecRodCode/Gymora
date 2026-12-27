import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/muscle.dart';

const _folder = 'assets/exercises';

/// Reads the catalog that ships with the app, so it works offline.
Future<List<Exercise>> loadExerciseCatalog(AssetBundle bundle) async {
  final (catalog, guides) = await (
    bundle.load('$_folder/catalog.json'),
    bundle.load('$_folder/guides_es.json'),
  ).wait;
  final catalogBytes = Uint8List.sublistView(catalog);
  final guideBytes = Uint8List.sublistView(guides);
  // Off the main isolate so that parsing does not drop frames.
  return Isolate.run(
    () => parseExerciseCatalog(
      utf8.decode(catalogBytes),
      utf8.decode(guideBytes),
    ),
  );
}

/// Joins the English catalog with our Spanish guides. Exercises that have a
/// guide go first; each part is in alphabetical order.
List<Exercise> parseExerciseCatalog(String catalogJson, String guidesJson) {
  final guides = jsonDecode(guidesJson) as Map<String, dynamic>;
  final exercises = [
    for (final entry in jsonDecode(catalogJson) as List)
      _toExercise(
        entry as Map<String, dynamic>,
        guides[entry['id']] as Map<String, dynamic>?,
      ),
  ];
  return exercises..sort((a, b) {
    if (a.hasGuide != b.hasGuide) return a.hasGuide ? -1 : 1;
    return a.name.compareTo(b.name);
  });
}

Exercise _toExercise(Map<String, dynamic> entry, Map<String, dynamic>? guide) {
  final id = entry['id'] as String;
  final englishName = entry['name'] as String;
  return Exercise(
    id: id,
    name: guide?['name'] as String? ?? englishName,
    englishName: englishName,
    primaryMuscles: _muscles(entry['primaryMuscles']),
    secondaryMuscles: _muscles(entry['secondaryMuscles']),
    equipment: Equipment.fromKey(entry['equipment'] as String?),
    steps: _strings(guide?['steps'] ?? entry['instructions']),
    mistakes: _strings(guide?['mistakes']),
    illustrations: [
      for (var i = 0; i < (guide?['illustrations'] as int? ?? 0); i++)
        '$_folder/illustrations/$id.$i.webp',
    ],
    hasGuide: guide != null,
    tracksTime: guide?['tracksTime'] as bool? ?? false,
    perSide: guide?['perSide'] as bool? ?? false,
  );
}

List<String> _strings(Object? list) => [...?(list as List?)?.cast<String>()];

List<Muscle> _muscles(Object? list) => [
  for (final key in _strings(list)) Muscle.fromKey(key),
];
