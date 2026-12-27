import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/weight_text.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../calendar/presentation/day_text.dart';
import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/exercise_picker_screen.dart';
import '../../routines/presentation/routine_providers.dart';
import '../../warm_up/presentation/warm_up_card.dart';
import '../domain/suggestions.dart';
import '../domain/weight_increase.dart';
import '../domain/weight_steps.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'sets_sheet.dart';
import 'training_settings_provider.dart';
import 'weight_dialog.dart';
import 'workout_exercise_card.dart';
import 'workout_providers.dart';
import 'workout_text.dart';

/// Where the exercises of a workout are marked, while training or later.
class WorkoutScreen extends ConsumerWidget {
  const WorkoutScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workout = ref.watch(workoutProvider(id));
    final lastTimes = ref.watch(lastTimesProvider(id)).value;
    final routines = ref.watch(routinesProvider).value;
    final catalog = ref.watch(exerciseCatalogProvider).value;

    if (workout.hasValue && workout.value == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Entrenamiento no encontrado',
            message: 'Vuelve a Hoy para empezar otro.',
          ),
        ),
      );
    }
    return switch ((workout.value, lastTimes, routines, catalog)) {
      (final workout?, final lastTimes?, final routines?, final catalog?) =>
        _Workout(
          workout: workout,
          routine: routines
              .where((routine) => routine.id == workout.routineId)
              .firstOrNull,
          lastTimes: lastTimes,
          catalog: catalog,
        ),
      _ => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _Workout extends ConsumerStatefulWidget {
  const _Workout({
    required this.workout,
    required this.routine,
    required this.lastTimes,
    required this.catalog,
  });

  final Workout workout;

  /// Null when it was deleted.
  final Routine? routine;
  final Map<String, List<ExerciseSession>> lastTimes;
  final ExerciseCatalog catalog;

  @override
  ConsumerState<_Workout> createState() => _WorkoutState();
}

class _WorkoutState extends ConsumerState<_Workout> {
  final _added = <WorkoutItem>[];

  /// The buttons decide what happens to the workout, so leaving does not.
  bool _isClosing = false;

  List<WorkoutItem> get _items => workoutItems(
    routine: widget.routine,
    workout: widget.workout,
    added: _added,
  );

  Exercise? _exerciseOf(WorkoutItem item) => widget.catalog
      .familyOf(item.exerciseId)
      ?.methodFor(item.exerciseId)
      .exercise;

  String _nameOf(WorkoutItem item) =>
      widget.catalog.familyOf(item.exerciseId)?.name ??
      'Ejercicio no disponible';

  List<WorkoutSet> _lastTimeOf(WorkoutItem item) =>
      widget.lastTimes[item.exerciseId]?.first.sets ?? const [];

  /// Null when it is not time for more weight.
  double? _nextWeightOf(WorkoutItem item) =>
      switch ((_exerciseOf(item), widget.lastTimes[item.exerciseId])) {
        (final exercise?, final lastTimes?) => nextWeight(
          item,
          exercise: exercise,
          lastTimes: lastTimes,
          day: widget.workout.day,
          settings: ref.read(trainingSettingsProvider),
        ),
        _ => null,
      };

  /// What marking it saves. Null when the weight is unknown.
  List<WorkoutSet>? _suggestedFor(WorkoutItem item) {
    final suggested = suggestedSets(
      item,
      lastTime: _lastTimeOf(item),
      usesBodyWeight: _exerciseOf(item)?.equipment == Equipment.bodyOnly,
    );
    final chosen = ref
        .read(chosenWeightsProvider)
        .of(widget.workout.id)[item.exerciseId];
    return chosen == null
        ? suggested
        : setsWithWeight(chosen, item, suggested: suggested);
  }

  double? _stepOf(WorkoutItem item) =>
      ref.read(trainingSettingsProvider).stepOf(_exerciseOf(item)?.equipment);

  void _chooseWeight(WorkoutItem item, double kg) => ref
      .read(chosenWeightsProvider.notifier)
      .choose(widget.workout.id, item.exerciseId, kg);

  /// Returns whether it was written.
  Future<bool> _typeWeight(WorkoutItem item) async {
    final kg = await WeightDialog.open(
      context,
      title: _nameOf(item),
      hint: weightHint(_exerciseOf(item)?.equipment),
      initial: switch (_suggestedFor(item)) {
        final sets? => topWeight(sets),
        null => null,
      },
    );
    if (kg == null || !mounted) return false;
    _chooseWeight(item, kg);
    return true;
  }

  Future<void> _save(WorkoutItem item, List<WorkoutSet> sets) async => ref
      .read(workoutRepositoryProvider)
      ?.saveSets(widget.workout.id, item.exerciseId, sets);

  Future<List<WorkoutSet>?> _askFor(WorkoutItem item) {
    final done = widget.workout.setsOf(item.exerciseId);
    return SetsSheet.open(
      context,
      title: _nameOf(item),
      exercise: _exerciseOf(item),
      weightStep: _stepOf(item),
      item: item,
      initial: done.isEmpty ? _suggestedFor(item) : done,
      lastTime: _lastTimeOf(item),
      isDone: done.isNotEmpty,
      onShowGuide: () => _showGuide(item),
    );
  }

  Future<void> _edit(WorkoutItem item) async {
    final sets = await _askFor(item);
    if (sets != null && mounted) await _save(item, sets);
  }

  Future<void> _toggle(WorkoutItem item) async {
    if (item.isDoneIn(widget.workout)) return _save(item, const []);
    if (_suggestedFor(item) == null && !await _typeWeight(item)) return;
    await _save(item, _suggestedFor(item)!);
  }

  void _showGuide(WorkoutItem item) => context.go(
    AppRoutes.exerciseIn(
      GoRouterState.of(context).matchedLocation,
      item.exerciseId,
    ),
  );

  Future<void> _addExercise() async {
    final exercise = await ExercisePickerScreen.open(context);
    if (exercise == null || !mounted) return;
    final item = WorkoutItem(
      exerciseId: exercise.id,
      targetSets: RoutineExercise.defaultSets,
      targetReps: exercise.tracksTime
          ? RoutineExercise.defaultSeconds
          : RoutineExercise.defaultReps,
    );
    setState(() => _added.add(item));
    await _edit(item);
  }

  /// Such as "10 kg". Null when the exercise has none.
  String? _weightOf(WorkoutItem item) => switch (_suggestedFor(item)) {
    null => 'Sin peso',
    final sets => switch (topWeight(sets)) {
      0 => null,
      final kg => '${weightText(kg)} kg',
    },
  };

  /// Offers to mark what is pending, for those who do not touch the phone while
  /// they train.
  Future<void> _finish() async {
    final workout = widget.workout;
    final pending = [
      for (final item in _items)
        if (!item.isDoneIn(workout)) item,
    ];
    var hasSets = workout.sets.isNotEmpty;
    if (pending.isNotEmpty) {
      final didThem = await ask(
        context,
        title: hasSets ? '¿Hiciste también lo que falta?' : '¿Hiciste todo?',
        content: _Pending([
          for (final item in pending)
            (name: _nameOf(item), weight: _weightOf(item)),
        ]),
        yes: 'Sí, marcar',
        no: 'No',
      );
      if (didThem == null || !mounted) return;
      if (didThem) {
        for (final item in pending) {
          if (_suggestedFor(item) == null && !await _typeWeight(item)) return;
          await _save(item, _suggestedFor(item)!);
          if (!mounted) return;
        }
        hasSets = true;
      }
    }
    final repository = ref.read(workoutRepositoryProvider);
    _close();
    await (hasSets
        ? repository?.finish(workout)
        : repository?.delete(workout.id));
  }

  Future<void> _delete() async {
    if (widget.workout.sets.isNotEmpty) {
      final confirmed = await confirm(
        context,
        title: '¿Borrar este entrenamiento?',
        message: 'Se pierde lo que marcaste.',
        action: 'Borrar',
        cancel: 'Cancelar',
      );
      if (!confirmed || !mounted) return;
    }
    final repository = ref.read(workoutRepositoryProvider);
    _close();
    await repository?.delete(widget.workout.id);
  }

  void _close() {
    _isClosing = true;
    context.pop();
  }

  /// Someone opened a past day and left it empty.
  void _onLeft() {
    final workout = widget.workout;
    if (_isClosing ||
        workout.sets.isNotEmpty ||
        workout.isActive(DateTime.now())) {
      return;
    }
    ref.read(workoutRepositoryProvider)?.delete(workout.id);
  }

  @override
  Widget build(BuildContext context) {
    final workout = widget.workout;
    final items = _items;
    final (:done, :total) = workoutProgress(items, workout);
    final theme = Theme.of(context);
    final now = DateTime.now();
    ref.watch(chosenWeightsProvider);
    final settings = ref.watch(trainingSettingsProvider);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final nextWeights = {
      if (workout.finishedAt == null)
        for (final item in items)
          if (!item.isDoneIn(workout)) item: ?_nextWeightOf(item),
    };

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _onLeft();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.routine?.name ?? 'Entrenamiento',
            // The whole name, which often has three muscles.
            maxLines: 2,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Borrar entrenamiento',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(6),
            child: WorkoutProgressBar(done: done, total: total),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            if (!workout.isOn(now)) ...[
              Text(dayTitle(workout.day), style: theme.textTheme.bodyLarge),
              const SizedBox(height: 4),
            ],
            Text(
              workout.finishedAt == null
                  ? 'Marca cada ejercicio cuando lo termines, o todos al '
                        'final. Tócalo si cambiaron las series.'
                  : 'Toca un ejercicio para corregirlo.',
              style: muted,
            ),
            if (nextWeights.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                settings.timesToIncrease == 1
                    ? 'Botón amarillo: ya lo lograste, prueba un poco más.'
                    : 'Botón amarillo: ya lo lograste '
                          '${settings.timesToIncrease} veces seguidas, prueba '
                          'un poco más.',
                style: muted,
              ),
            ],
            const SizedBox(height: 16),
            // It is late for that on a past day.
            if (widget.routine case final routine?
                when settings.showsWarmUp &&
                    workout.isActive(now) &&
                    routine.exercises.isNotEmpty) ...[
              WarmUpCard(routine),
              const SizedBox(height: 12),
            ],
            for (final item in items) ...[
              WorkoutExerciseCard(
                item: item,
                family: widget.catalog.familyOf(item.exerciseId),
                sets: workout.setsOf(item.exerciseId),
                suggested: _suggestedFor(item),
                nextWeight: nextWeights[item],
                weightStep: _stepOf(item),
                onWeight: (kg) => _chooseWeight(item, kg),
                onTypeWeight: () => _typeWeight(item),
                onEdit: () => _edit(item),
                onToggle: () => _toggle(item),
                onShowGuide: () => _showGuide(item),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _addExercise,
              icon: const Icon(Icons.add),
              label: const Text('Agregar ejercicio'),
            ),
          ],
        ),
        bottomNavigationBar: workout.finishedAt != null || items.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: FilledButton(
                    onPressed: _finish,
                    child: Text(
                      workout.isActive(now)
                          ? 'Terminar entrenamiento'
                          : 'Guardar entrenamiento',
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// What is about to be marked, with its weight.
class _Pending extends StatelessWidget {
  const _Pending(this.exercises);

  final List<({String name, String? weight})> exercises;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      child: Column(
        children: [
          for (final (:name, :weight) in exercises)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(name, style: text.bodyLarge)),
                  if (weight != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      weight,
                      style: text.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class WorkoutProgressBar extends StatelessWidget {
  const WorkoutProgressBar({
    super.key,
    required this.done,
    required this.total,
  });

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: total == 0 ? 0 : done / total,
    minHeight: 6,
    color: AppColors.yellow,
    backgroundColor: Theme.of(context).colorScheme.outlineVariant,
    semanticsLabel: '$done de $total ejercicios',
  );
}
