import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exercise_catalog.dart';
import '../domain/exercise.dart';

final exerciseCatalogProvider = FutureProvider<List<Exercise>>(
  (ref) => loadExerciseCatalog(rootBundle),
);
