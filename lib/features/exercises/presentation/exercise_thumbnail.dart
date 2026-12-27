import 'package:material_ui/material_ui.dart';

import '../domain/exercise.dart';
import 'exercise_illustration.dart';

/// Small picture of the end of the movement.
class ExerciseThumbnail extends StatelessWidget {
  const ExerciseThumbnail(this.exercise, {super.key, this.size = 68});

  /// Null when it is not in the catalog of this version of the app.
  final Exercise? exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 6),
      child: switch (exercise?.illustrations) {
        [..., final last] => ExerciseIllustration(path: last, size: size),
        _ => ColoredBox(
          color: colors.surfaceContainer,
          child: SizedBox.square(
            dimension: size,
            child: Icon(Icons.fitness_center, color: colors.onSurfaceVariant),
          ),
        ),
      },
    );
  }
}
