import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/number_stepper.dart';
import '../../exercises/domain/exercise_family.dart';
import '../domain/routine.dart';

/// Changes the method, sets and repetitions of an exercise in a routine.
class RoutineExerciseSheet extends StatefulWidget {
  const RoutineExerciseSheet._({
    required this.family,
    required this.initial,
    required this.onChanged,
    required this.onRemoved,
  });

  /// Null when the exercise is not in the catalog of this version of the app.
  final ExerciseFamily? family;
  final RoutineExercise initial;
  final ValueChanged<RoutineExercise> onChanged;
  final VoidCallback onRemoved;

  static Future<void> open(
    BuildContext context, {
    required ExerciseFamily? family,
    required RoutineExercise exercise,
    required ValueChanged<RoutineExercise> onChanged,
    required VoidCallback onRemoved,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => RoutineExerciseSheet._(
      family: family,
      initial: exercise,
      onChanged: onChanged,
      onRemoved: onRemoved,
    ),
  );

  @override
  State<RoutineExerciseSheet> createState() => _RoutineExerciseSheetState();
}

class _RoutineExerciseSheetState extends State<RoutineExerciseSheet> {
  late RoutineExercise _exercise = widget.initial;

  void _change(RoutineExercise exercise) {
    setState(() => _exercise = exercise);
    widget.onChanged(exercise);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final methods = widget.family?.methods ?? const [];
    final details = widget.family?.methodFor(_exercise.exerciseId).exercise;
    final tracksTime = details?.tracksTime ?? false;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.family?.name ?? 'Ejercicio no disponible',
            style: theme.textTheme.headlineSmall,
          ),
          if (methods.length > 1) ...[
            const SizedBox(height: 12),
            Text('Método', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                for (final ExerciseMethod(:label, :exercise) in methods)
                  ChoiceChip(
                    label: Text(label),
                    selected: exercise.id == _exercise.exerciseId,
                    onSelected: (_) =>
                        _change(_exercise.copyWith(exerciseId: exercise.id)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          NumberStepper(
            label: 'Series',
            value: _exercise.sets,
            max: RoutineExercise.maxSets,
            onChanged: (sets) => _change(_exercise.copyWith(sets: sets)),
          ),
          NumberStepper(
            label: [
              tracksTime ? 'Segundos' : 'Repeticiones',
              if (details?.perSide ?? false) 'por lado',
            ].join(' '),
            value: _exercise.reps,
            step: tracksTime ? 5 : 1,
            max: RoutineExercise.maxReps,
            onChanged: (reps) => _change(_exercise.copyWith(reps: reps)),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Listo'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onRemoved();
            },
            child: const Text('Quitar de la rutina'),
          ),
        ],
      ),
    );
  }
}
