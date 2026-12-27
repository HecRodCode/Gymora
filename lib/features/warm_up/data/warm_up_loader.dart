import 'dart:convert';

import 'package:flutter/services.dart';

import '../../exercises/domain/muscle.dart';
import '../domain/warm_up.dart';

const _folder = 'assets/exercises';
const warmUpFile = '$_folder/warm_up_es.json';

/// Reads the warm-up that ships with the app.
Future<WarmUp> loadWarmUp(AssetBundle bundle) async =>
    parseWarmUp(await bundle.loadString(warmUpFile));

WarmUp parseWarmUp(String json) {
  final warmUp = jsonDecode(json) as Map<String, dynamic>;
  return WarmUp(
    cardio: _toStep(warmUp['cardio'] as Map<String, dynamic>),
    movements: [
      for (final movement in warmUp['movements'] as List)
        _toStep(movement as Map<String, dynamic>),
    ],
  );
}

WarmUpStep _toStep(Map<String, dynamic> step) => WarmUpStep(
  name: step['name'] as String,
  amount: step['amount'] as String,
  text: step['text'] as String,
  pictures: [
    for (final picture in step['pictures'] as List) '$_folder/$picture',
  ],
  muscles: {
    for (final muscle in step['muscles'] as List? ?? const [])
      MuscleGroup.values.byName(muscle as String),
  },
);
