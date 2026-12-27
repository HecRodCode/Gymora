import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/exercise_picker_screen.dart';
import '../../routines/presentation/routine_providers.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'workout_exercise_card.dart';
import 'workout_providers.dart';

/// Where the sets of a workout are marked while training.
class WorkoutScreen extends ConsumerWidget {
  const WorkoutScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workout = ref.watch(workoutProvider(id));
    final lastTime = ref.watch(lastTimeProvider(id)).value;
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
    return switch ((workout.value, lastTime, routines, catalog)) {
      (final workout?, final lastTime?, final routines?, final catalog?) =>
        _Workout(
          workout: workout,
          routine: routines
              .where((routine) => routine.id == workout.routineId)
              .firstOrNull,
          lastTime: lastTime,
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
    required this.lastTime,
    required this.catalog,
  });

  final Workout workout;

  /// Null when it was deleted.
  final Routine? routine;
  final Map<String, List<WorkoutSet>> lastTime;
  final ExerciseCatalog catalog;

  @override
  ConsumerState<_Workout> createState() => _WorkoutState();
}

class _WorkoutState extends ConsumerState<_Workout> {
  final _added = <WorkoutItem>[];
  final _cards = <String, GlobalKey>{};

  /// The exercise whose sets are shown.
  late String? _open = _nextPending(after: -1)?.exerciseId;

  List<WorkoutItem> get _items => workoutItems(
    routine: widget.routine,
    workout: widget.workout,
    added: _added,
  );

  /// The first exercise with sets to do after that index, or from the start.
  WorkoutItem? _nextPending({required int after}) {
    final items = _items;
    return [
      ...items.skip(after + 1),
      ...items.take(after + 1),
    ].where((item) => !item.isDoneIn(widget.workout)).firstOrNull;
  }

  @override
  void didUpdateWidget(_Workout old) {
    super.didUpdateWidget(old);
    final items = _items;
    final index = items.indexWhere((item) => item.exerciseId == _open);
    if (index < 0) return;
    final item = items[index];
    // Finishing an exercise opens the next one.
    if (item.isDoneIn(widget.workout) && !item.isDoneIn(old.workout)) {
      _open = _nextPending(after: index)?.exerciseId;
      _showOpenCard();
    }
  }

  void _showOpenCard() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final card = _cards[_open]?.currentContext;
    if (card == null) return;
    Scrollable.ensureVisible(
      card,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  });

  Future<void> _addExercise() async {
    final exercise = await ExercisePickerScreen.open(context);
    if (exercise == null || !mounted) return;
    setState(() {
      _added.add(
        WorkoutItem(
          exerciseId: exercise.id,
          targetSets: RoutineExercise.defaultSets,
          targetReps: exercise.tracksTime
              ? RoutineExercise.defaultSeconds
              : RoutineExercise.defaultReps,
        ),
      );
      _open = exercise.id;
    });
    _showOpenCard();
  }

  Future<void> _finish() async {
    final (:done, :total) = workoutProgress(_items, widget.workout);
    final pending = total - done;
    if (pending > 0) {
      final confirmed = await confirm(
        context,
        title: '¿Terminar el entrenamiento?',
        message: pending == 1
            ? 'Te falta 1 serie.'
            : 'Te faltan $pending series.',
        action: 'Terminar',
        cancel: 'Seguir entrenando',
      );
      if (!confirmed || !mounted) return;
    }
    final repository = ref.read(workoutRepositoryProvider);
    context.go(AppRoutes.today);
    await repository?.finish(widget.workout.id);
  }

  Future<void> _delete() async {
    if (widget.workout.sets.isNotEmpty) {
      final confirmed = await confirm(
        context,
        title: '¿Borrar este entrenamiento?',
        message: 'Se pierden las series que marcaste.',
        action: 'Borrar',
        cancel: 'Cancelar',
      );
      if (!confirmed || !mounted) return;
    }
    final repository = ref.read(workoutRepositoryProvider);
    context.go(AppRoutes.today);
    await repository?.delete(widget.workout.id);
  }

  @override
  Widget build(BuildContext context) {
    final workout = widget.workout;
    final repository = ref.watch(workoutRepositoryProvider);
    final items = _items;
    final (:done, :total) = workoutProgress(items, workout);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routine?.name ?? 'Entrenamiento'),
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
      // Not lazy, so that it can scroll to any card.
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items) ...[
              WorkoutExerciseCard(
                key: _cards[item.exerciseId] ??= GlobalKey(),
                item: item,
                family: widget.catalog.familyOf(item.exerciseId),
                sets: workout.setsOf(item.exerciseId),
                lastTime: widget.lastTime[item.exerciseId] ?? const [],
                isOpen: item.exerciseId == _open,
                onToggle: () => setState(
                  () =>
                      _open = item.exerciseId == _open ? null : item.exerciseId,
                ),
                onShowGuide: () => context.go(
                  AppRoutes.workoutExerciseFor(workout.id, item.exerciseId),
                ),
                onSaved: (set) => repository?.saveSet(workout.id, set),
                onRemoved: (set) => repository?.removeSet(workout.id, set),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _addExercise,
              icon: const Icon(Icons.add),
              label: const Text('Agregar ejercicio'),
            ),
            if (workout.finishedAt == null && done > 0) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _finish,
                child: const Text('Terminar entrenamiento'),
              ),
            ],
          ],
        ),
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
    semanticsLabel: '$done de $total series',
  );
}
