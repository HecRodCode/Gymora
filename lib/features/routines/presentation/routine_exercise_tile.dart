import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../domain/routine.dart';
import 'routine_text.dart';

/// An exercise of a routine with how much of it to do.
class RoutineExerciseTile extends ConsumerWidget {
  const RoutineExerciseTile({
    super.key,
    required this.exercise,
    required this.onTap,
    this.trailing,
  });

  static const _thumbnail = 68.0;

  final RoutineExercise exercise;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final family = ref
        .watch(exerciseCatalogProvider)
        .value
        ?.familyOf(exercise.exerciseId);
    final method = family?.methodFor(exercise.exerciseId);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: switch (method?.exercise.illustrations) {
                [..., final last] => ExerciseIllustration(
                  path: last,
                  size: _thumbnail,
                ),
                _ => ColoredBox(
                  color: theme.colorScheme.surfaceContainer,
                  child: SizedBox.square(
                    dimension: _thumbnail,
                    child: Icon(
                      Icons.fitness_center,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              },
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    family?.name ?? 'Ejercicio no disponible',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (method != null && family!.methods.length > 1)
                    Text(
                      method.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  Text(
                    targetText(exercise, method?.exercise),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
