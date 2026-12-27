import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/done_mark.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_text.dart';
import '../../routines/presentation/with_muscles.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'workout_text.dart';

/// What was done in a workout, at a glance.
class WorkoutSummaryCard extends StatelessWidget {
  const WorkoutSummaryCard({
    super.key,
    required this.workout,
    required this.routine,
    required this.label,
    required this.onTap,
  });

  final Workout workout;

  /// Null when it was deleted.
  final Routine? routine;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = workoutItems(routine: null, workout: workout).length;

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: WithMuscles(
                  routine,
                  isBelow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.bodyMedium),
                      Text(
                        routine?.name ?? 'Entrenamiento',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          exerciseCount(done),
                          setCount(workout.sets.length),
                          if (workout.duration case final duration?)
                            ?durationText(duration),
                        ].join(' · '),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const DoneMark(),
            ],
          ),
        ),
      ),
    );
  }
}
