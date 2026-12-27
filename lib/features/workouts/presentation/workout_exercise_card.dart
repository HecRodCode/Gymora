import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise_family.dart';
import '../../exercises/presentation/exercise_thumbnail.dart';
import '../../routines/presentation/routine_text.dart';
import '../domain/suggestions.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'set_sheet.dart';
import 'workout_text.dart';

/// An exercise of the workout. When it is open, its sets can be marked.
class WorkoutExerciseCard extends StatefulWidget {
  const WorkoutExerciseCard({
    super.key,
    required this.item,
    required this.family,
    required this.sets,
    required this.lastTime,
    required this.isOpen,
    required this.onToggle,
    required this.onShowGuide,
    required this.onSaved,
    required this.onRemoved,
  });

  final WorkoutItem item;

  /// Null when it is not in the catalog of this version of the app.
  final ExerciseFamily? family;

  /// Those already done.
  final List<WorkoutSet> sets;
  final List<WorkoutSet> lastTime;
  final bool isOpen;
  final VoidCallback onToggle;
  final VoidCallback onShowGuide;
  final ValueChanged<WorkoutSet> onSaved;
  final ValueChanged<WorkoutSet> onRemoved;

  @override
  State<WorkoutExerciseCard> createState() => _WorkoutExerciseCardState();
}

class _WorkoutExerciseCardState extends State<WorkoutExerciseCard> {
  /// Sets the user added over the goal.
  int _extraSets = 0;

  late final _method = widget.family?.methodFor(widget.item.exerciseId);

  int get _setCount => math.max(
    widget.item.targetSets + _extraSets,
    widget.sets.lastOrNull?.number ?? 0,
  );

  WorkoutSet? _done(int number) =>
      widget.sets.where((set) => set.number == number).firstOrNull;

  double? _weightFor(int number) =>
      _done(number)?.weightKg ??
      suggestedWeight(
        number: number,
        today: widget.sets,
        lastTime: widget.lastTime,
      ) ??
      (_method?.exercise.equipment == Equipment.bodyOnly ? 0 : null);

  void _save(int number, {required double weightKg, required int reps}) =>
      widget.onSaved(
        WorkoutSet(
          exerciseId: widget.item.exerciseId,
          number: number,
          reps: reps,
          weightKg: weightKg,
        ),
      );

  Future<void> _edit(int number) async {
    final result = await SetSheet.open(
      context,
      title: 'Serie $number',
      exercise: _method?.exercise,
      weightKg: _weightFor(number),
      reps: _done(number)?.reps ?? widget.item.targetReps,
    );
    if (result == null || !mounted) return;
    _save(number, weightKg: result.weightKg, reps: result.reps);
  }

  void _toggle(int number) {
    if (_done(number) case final set?) return widget.onRemoved(set);
    final weightKg = _weightFor(number);
    if (weightKg == null) {
      _edit(number);
    } else {
      _save(number, weightKg: weightKg, reps: widget.item.targetReps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_header(theme), if (widget.isOpen) _sets(theme)],
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final isDone = widget.sets.length >= widget.item.targetSets;
    return InkWell(
      onTap: widget.onToggle,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ExerciseThumbnail(_method?.exercise, size: 60),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.family?.name ?? 'Ejercicio no disponible',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  if (_method != null && widget.family!.methods.length > 1)
                    Text(_method.label, style: muted),
                  Text(
                    isDone
                        ? '${setCount(widget.sets.length)}, listo'
                        : '${widget.sets.length} de '
                              '${setCount(widget.item.targetSets)}',
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isDone)
              const _DoneMark()
            else
              Icon(
                widget.isOpen ? Icons.expand_less : Icons.expand_more,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }

  Widget _sets(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meta: ${goalText(sets: widget.item.targetSets, reps: widget.item.targetReps, exercise: _method?.exercise)}',
          style: theme.textTheme.bodyMedium,
        ),
        if (widget.lastTime.isNotEmpty)
          Text(
            'Última vez: ${lastTimeText(widget.lastTime, _method?.exercise)}',
            style: theme.textTheme.bodyMedium,
          ),
        const SizedBox(height: 8),
        for (var number = 1; number <= _setCount; number++)
          _SetRow(
            number: number,
            isDone: _done(number) != null,
            text: setText(
              weightKg: _weightFor(number),
              reps: _done(number)?.reps ?? widget.item.targetReps,
              exercise: _method?.exercise,
            ),
            onEdit: () => _edit(number),
            onToggle: () => _toggle(number),
          ),
        Wrap(
          spacing: 8,
          children: [
            if (_setCount < WorkoutSet.maxNumber)
              TextButton.icon(
                onPressed: () => setState(() => _extraSets++),
                icon: const Icon(Icons.add),
                label: const Text('Agregar serie'),
              ),
            if (_method != null)
              TextButton.icon(
                onPressed: widget.onShowGuide,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Cómo se hace'),
              ),
          ],
        ),
      ],
    ),
  );
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.number,
    required this.isDone,
    required this.text,
    required this.onEdit,
    required this.onToggle,
  });

  final int number;
  final bool isDone;
  final String text;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 24),
          child: Text(
            '$number',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            button: true,
            hint: 'Cambiar la serie $number',
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  text,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: isDone ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: isDone ? 'Quitar serie $number' : 'Marcar serie $number',
          onPressed: onToggle,
          icon: isDone
              ? const _DoneMark()
              : Icon(
                  Icons.circle_outlined,
                  size: _DoneMark.size,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
        ),
      ],
    );
  }
}

class _DoneMark extends StatelessWidget {
  const _DoneMark();

  static const size = 32.0;

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(color: AppColors.yellow, shape: BoxShape.circle),
    child: SizedBox.square(
      dimension: size,
      child: Icon(Icons.check, size: 20, color: AppColors.ink),
    ),
  );
}
