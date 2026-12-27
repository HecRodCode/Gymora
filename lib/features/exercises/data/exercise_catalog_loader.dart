import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../domain/equipment.dart';
import '../domain/exercise.dart';
import '../domain/exercise_catalog.dart';
import '../domain/exercise_family.dart';
import '../domain/muscle.dart';
import '../domain/position_cue.dart';

const _folder = 'assets/exercises';

/// Side of the pictures, which the points of a position refer to.
const _pictureSide = 720.0;

/// The files that make up the catalog.
const exerciseCatalogFiles = [
  '$_folder/catalog.json',
  '$_folder/extra.json',
  '$_folder/guides_es.json',
  '$_folder/families_es.json',
];

/// Reads the catalog that ships with the app, so it works offline.
Future<ExerciseCatalog> loadExerciseCatalog(AssetBundle bundle) async {
  final bytes = [
    for (final file in exerciseCatalogFiles)
      Uint8List.sublistView(await bundle.load(file)),
  ];
  // Off the main isolate so that parsing does not drop frames.
  return Isolate.run(
    () => parseExerciseCatalog([for (final file in bytes) utf8.decode(file)]),
  );
}

/// Joins the contents of [exerciseCatalogFiles], in the same order.
ExerciseCatalog parseExerciseCatalog(List<String> files) {
  final [catalog, extra, guides, families] = files.map(jsonDecode).toList();
  final exercises = {
    for (final entry in [...catalog as List, ...extra as List])
      entry['id'] as String: _toExercise(
        entry as Map<String, dynamic>,
        (guides as Map<String, dynamic>)[entry['id']] as Map<String, dynamic>?,
      ),
  };

  final grouped = [
    for (final family in families as List)
      ExerciseFamily(
        name: family['name'] as String,
        methods: [
          for (final method in family['methods'] as List)
            ExerciseMethod(
              label: method['label'] as String,
              // Removed so that it is not listed again on its own.
              exercise: exercises.remove(method['id'])!,
            ),
        ],
      ),
  ];
  final single = [
    for (final exercise in exercises.values)
      ExerciseFamily(
        name: exercise.name,
        methods: [
          ExerciseMethod(label: exercise.equipment.label, exercise: exercise),
        ],
      ),
  ];
  return ExerciseCatalog(
    [...grouped, ...single]..sort((a, b) {
      if (a.hasGuide != b.hasGuide) return a.hasGuide ? -1 : 1;
      return a.name.compareTo(b.name);
    }),
  );
}

Exercise _toExercise(Map<String, dynamic> entry, Map<String, dynamic>? guide) {
  final id = entry['id'] as String;
  final englishName = entry['name'] as String;
  final illustrations = [
    for (var i = 0; i < (guide?['illustrations'] as int? ?? 0); i++)
      '$_folder/illustrations/$id.$i.webp',
  ];
  return Exercise(
    id: id,
    name: guide?['name'] as String? ?? englishName,
    englishName: englishName,
    primaryMuscles: _muscles(entry['primaryMuscles']),
    secondaryMuscles: _muscles(entry['secondaryMuscles']),
    equipment: Equipment.fromKey(
      (guide?['equipment'] ?? entry['equipment']) as String?,
    ),
    steps: _strings(guide?['steps'] ?? entry['instructions']),
    position: [
      for (final cue in guide?['position'] as List? ?? const [])
        PositionCue(
          title: cue['title'] as String,
          text: cue['text'] as String,
          picture: illustrations[cue['picture'] as int],
          mark: CueMark.values.byName(cue['mark'] as String),
          points: [
            for (final [x as num, y as num] in cue['points'] as List)
              Offset(x / _pictureSide, y / _pictureSide),
          ],
        ),
    ],
    mistakes: _strings(guide?['mistakes']),
    illustrations: illustrations,
    hasGuide: guide != null,
    tracksTime: guide?['tracksTime'] as bool? ?? false,
    perSide: guide?['perSide'] as bool? ?? false,
  );
}

List<String> _strings(Object? list) => [...?(list as List?)?.cast<String>()];

List<Muscle> _muscles(Object? list) => [
  for (final key in _strings(list)) Muscle.fromKey(key),
];
