import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router/app_routes.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/empty_state.dart';
import '../routines/domain/routine.dart';
import '../routines/presentation/routine_card.dart';
import '../routines/presentation/routine_providers.dart';
import '../routines/presentation/routine_text.dart';
import '../workouts/domain/suggestions.dart';
import '../workouts/domain/workout.dart';
import '../workouts/domain/workout_item.dart';
import '../workouts/presentation/workout_providers.dart';
import '../workouts/presentation/workout_screen.dart';
import '../workouts/presentation/workout_text.dart';

/// The workout going on, or what to do next.
class TodayWorkout extends ConsumerWidget {
  const TodayWorkout({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final latest = ref.watch(latestWorkoutsProvider);
    // On a new phone the routines may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;

    return switch ((routines, latest)) {
      (AsyncValue(value: final routines?), AsyncValue(value: final latest?))
          when routines.isNotEmpty || latest.isNotEmpty || !isLoading =>
        _Today(now: now, routines: routines, latest: latest),
      (AsyncValue(hasError: true), _) ||
      (_, AsyncValue(hasError: true)) => const EmptyState(
        title: 'No se pudieron abrir tus datos',
        message: 'Cierra la app y ábrela otra vez.',
      ),
      _ => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _Today extends ConsumerWidget {
  const _Today({
    required this.now,
    required this.routines,
    required this.latest,
  });

  final DateTime now;
  final List<Routine> routines;
  final List<Workout> latest;

  Routine? _routineOf(Workout workout) =>
      routines.where((r) => r.id == workout.routineId).firstOrNull;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = latest.where((w) => w.isActive(now)).firstOrNull;
    if (active != null) {
      return _ActiveCard(workout: active, routine: _routineOf(active));
    }

    Future<void> start(Routine routine) async {
      final id = await ref
          .read(workoutRepositoryProvider)
          ?.start(routineId: routine.id);
      if (id != null && context.mounted) context.go(AppRoutes.workoutFor(id));
    }

    final done = [
      for (final workout in latest)
        if (workout.isOn(now) && workout.sets.isNotEmpty) workout,
    ];
    final next = nextRoutine(routines, latest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final workout in done) ...[
          _DoneCard(workout: workout, routine: _routineOf(workout)),
          const SizedBox(height: 12),
        ],
        if (next == null)
          const _NoRoutines()
        else ...[
          if (done.isNotEmpty) const SizedBox(height: 12),
          _Title(done.isEmpty ? 'Te toca' : 'La próxima vez'),
          RoutineCard(
            next,
            action: done.isEmpty
                ? FilledButton(
                    onPressed: () => start(next),
                    child: const Text('Empezar'),
                  )
                : OutlinedButton(
                    onPressed: () => start(next),
                    child: const Text('Empezar ahora'),
                  ),
          ),
          if (routines.length > 1) ...[
            const SizedBox(height: 24),
            const _Title('Otras rutinas'),
            for (final routine in routines)
              if (routine.id != next.id) ...[
                RoutineCard(
                  routine,
                  action: OutlinedButton(
                    onPressed: () => start(routine),
                    child: const Text('Empezar'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );
}

class _NoRoutines extends StatelessWidget {
  const _NoRoutines();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const EmptyState(
        title: 'Aún no tienes rutinas',
        message: 'Elige un plan o crea la tuya para empezar a entrenar.',
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.go(AppRoutes.plans),
        child: const Text('Elegir un plan'),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => context.go(AppRoutes.calendar),
        child: const Text('Ir a Calendario'),
      ),
    ],
  );
}

class _ActiveCard extends StatelessWidget {
  const _ActiveCard({required this.workout, required this.routine});

  final Workout workout;
  final Routine? routine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:done, :total) = workoutProgress(
      workoutItems(routine: routine, workout: workout),
      workout,
    );
    return _Card(
      children: [
        Text('En curso', style: theme.textTheme.bodyMedium),
        Text(
          routine?.name ?? 'Entrenamiento',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: WorkoutProgressBar(done: done, total: total),
        ),
        const SizedBox(height: 8),
        Text(
          '$done de ${setCount(total)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => context.go(AppRoutes.workoutFor(workout.id)),
          child: const Text('Continuar'),
        ),
      ],
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard({required this.workout, required this.routine});

  final Workout workout;
  final Routine? routine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Card(
      onTap: () => context.go(AppRoutes.workoutFor(workout.id)),
      children: [
        Text('Entrenamiento de hoy, listo', style: theme.textTheme.bodyMedium),
        Text(
          routine?.name ?? 'Entrenamiento',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          [
            setCount(workout.sets.length),
            if (workout.duration case final duration?) durationText(duration),
          ].join(' · '),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainer,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
