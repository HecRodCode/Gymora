import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exercise_catalog_loader.dart';
import '../domain/exercise_catalog.dart';

final exerciseCatalogProvider = FutureProvider<ExerciseCatalog>(
  (ref) => loadExerciseCatalog(rootBundle),
);
