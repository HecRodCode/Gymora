import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/done_mark.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_family.dart';
import '../../exercises/presentation/exercise_thumbnail.dart';
import '../../routines/presentation/routine_text.dart';
import '../domain/weight_steps.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'weight_stepper.dart';
import 'workout_text.dart';

/// An exercise of the workout: its weight and a tap to mark it.
class WorkoutExerciseCard extends StatelessWidget {
  const WorkoutExerciseCard({
    super.key,
    required this.item,
    required this.family,
    required this.sets,
    required this.suggested,
    required this.nextWeight,
    required this.weightStep,
    required this.onWeight,
    required this.onTypeWeight,
    required this.onEdit,
    required this.onToggle,
    required this.onShowGuide,
  });

  final WorkoutItem item;

  /// Null when it is not in the catalog of this version of the app.
  final ExerciseFamily? family;

  /// What was done, or none when it is pending.
  final List<WorkoutSet> sets;

  /// What marking it saves. Null when the weight is unknown.
  final List<WorkoutSet>? suggested;

  /// The weight to try, when it is time for it.
  final double? nextWeight;

  /// Kilos that − and + change, or null for the usual ones.
  final double? weightStep;
  final ValueChanged<double> onWeight;
  final VoidCallback onTypeWeight;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onShowGuide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final method = family?.methodFor(item.exerciseId);
    final exercise = method?.exercise;
    final name = family?.name ?? 'Ejercicio no disponible';
    final isDone = sets.isNotEmpty;
    final suggested = this.suggested;
    final kg = suggested == null ? null : topWeight(suggested);

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Cómo se hace: $name',
                    child: InkWell(
                      onTap: exercise == null ? null : onShowGuide,
                      borderRadius: BorderRadius.circular(10),
                      child: ExerciseThumbnail(exercise, size: 60),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        if (method != null && family!.methods.length > 1)
                          Text(method.label, style: muted),
                        Text(
                          isDone
                              ? setsText(sets, exercise)
                              : _goalText(suggested, exercise),
                          style: isDone
                              ? theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                )
                              : muted,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isDone ? 'Desmarcar $name' : 'Marcar $name',
                    onPressed: onToggle,
                    icon: isDone
                        ? const DoneMark()
                        : Icon(
                            Icons.circle_outlined,
                            size: DoneMark.size,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                  ),
                ],
              ),
              if (!isDone && usesWeight(exercise, kg)) ...[
                const SizedBox(height: 8),
                WeightStepper(
                  name: name,
                  exercise: exercise,
                  kg: kg,
                  next: nextWeight,
                  step: weightStep,
                  onChanged: onWeight,
                  onType: onTypeWeight,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The weight goes apart, unless each set has its own.
  String _goalText(List<WorkoutSet>? suggested, Exercise? exercise) =>
      suggested != null &&
          suggested.any((set) => set.weightKg != suggested.first.weightKg)
      ? setsText(suggested, exercise)
      : goalText(
          sets: item.targetSets,
          reps: item.targetReps,
          exercise: exercise,
        );
}
