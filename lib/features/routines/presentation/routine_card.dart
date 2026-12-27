import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../domain/routine.dart';
import 'routine_text.dart';

/// A routine at a glance.
class RoutineCard extends ConsumerWidget {
  const RoutineCard(this.routine, {super.key, this.onTap, this.action});

  static const _thumbnail = 40.0;
  static const _maxThumbnails = 6;

  final Routine routine;
  final VoidCallback? onTap;

  /// Shown at the end, such as a button.
  final Widget? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final pictures = [
      for (final RoutineExercise(:exerciseId) in routine.exercises)
        ?catalog
            ?.familyOf(exerciseId)
            ?.methodFor(exerciseId)
            .exercise
            .illustrations
            .lastOrNull,
    ];

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                routine.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                routineSummary(routine),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (pictures.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final path in pictures.take(_maxThumbnails))
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ExerciseIllustration(
                          path: path,
                          size: _thumbnail,
                        ),
                      ),
                  ],
                ),
              ],
              if (action case final action?) ...[
                const SizedBox(height: 16),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
