import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/router/app_routes.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/widgets/empty_state.dart';
import '../calendar/presentation/day_text.dart';
import '../calendar/presentation/plan_providers.dart';
import '../routines/domain/routine.dart';
import '../routines/presentation/routine_card.dart';
import '../routines/presentation/routine_providers.dart';
import '../routines/presentation/routine_text.dart';
import '../routines/presentation/with_muscles.dart';
import '../workouts/domain/suggestions.dart';
import '../workouts/domain/workout.dart';
import '../workouts/domain/workout_item.dart';
import '../workouts/presentation/start_workout_button.dart';
import '../workouts/presentation/workout_providers.dart';
import '../workouts/presentation/workout_screen.dart';
import '../workouts/presentation/workout_summary_card.dart';

/// The workout going on, or what to do next.
class TodayWorkout extends ConsumerWidget {
  const TodayWorkout({super.key, required this.now});

  /// How far to look for the next planned day.
  static const _daysAhead = 30;

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = now.dateOnly;
    final routines = ref.watch(routinesProvider);
    final latest = ref.watch(latestWorkoutsProvider);
    final planned = ref.watch(
      plannedProvider((
        from: today.plusDays(-1),
        to: today.plusDays(_daysAhead),
      )),
    );
    // On a new phone the routines may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;

    return switch ((routines, latest, planned)) {
      (
        AsyncValue(value: final routines?),
        AsyncValue(value: final latest?),
        AsyncValue(value: final planned?),
      )
          when routines.isNotEmpty || latest.isNotEmpty || !isLoading =>
        _Today(now: now, routines: routines, latest: latest, planned: planned),
      (AsyncValue(hasError: true), _, _) ||
      (_, AsyncValue(hasError: true), _) ||
      (_, _, AsyncValue(hasError: true)) => const EmptyState(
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
    required this.planned,
  });

  final DateTime now;
  final List<Routine> routines;
  final List<Workout> latest;

  /// The id of the routine of each day since yesterday, in order.
  final Map<DateTime, String> planned;

  Routine? _routineWith(String? id) =>
      routines.where((routine) => routine.id == id).firstOrNull;

  List<Workout> _doneOn(DateTime day) => [
    for (final workout in latest)
      if (workout.isOn(day) && workout.sets.isNotEmpty) workout,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = now.dateOnly;
    final active = latest.where((w) => w.isActive(now)).firstOrNull;
    if (active != null) {
      return _ActiveCard(
        workout: active,
        routine: _routineWith(active.routineId),
      );
    }

    void open(Routine routine) =>
        context.go(AppRoutes.routineFor(AppRoutes.today, routine.id));

    final done = _doneOn(today);
    final plannedToday = _routineWith(planned[today]);
    final upcoming = planned.entries
        .where((entry) => entry.key.isAfter(today))
        .firstOrNull;
    final isPlannedToday = done.isEmpty && plannedToday != null;
    final next = isPlannedToday
        ? plannedToday
        : _routineWith(upcoming?.value) ?? nextRoutine(routines, latest);
    final isForToday = isPlannedToday || (done.isEmpty && upcoming == null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final workout in done) ...[
          WorkoutSummaryCard(
            workout: workout,
            routine: _routineWith(workout.routineId),
            label: 'Entrenamiento de hoy, listo',
            onTap: () => context.go(AppRoutes.workoutFor(workout.id)),
          ),
          const SizedBox(height: 24),
        ],
        ?_forgotten(context, ref, today.plusDays(-1)),
        if (next == null)
          const _NoRoutines()
        else ...[
          _Title(
            isForToday
                ? 'Te toca'
                : upcoming == null
                ? 'La próxima vez'
                : done.isEmpty
                ? 'Hoy descansas'
                : 'Sigue ${upcomingText(upcoming.key, today: today)}',
          ),
          if (done.isEmpty && !isForToday && upcoming != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Vuelves ${upcomingText(upcoming.key, today: today)} con esta '
                'rutina:',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          RoutineCard(
            next,
            onTap: () => open(next),
            action: StartWorkoutButton(routineId: next.id, isMain: isForToday),
          ),
          if (routines.length > 1) ...[
            const SizedBox(height: 24),
            const _Title('Otras rutinas'),
            for (final routine in routines)
              if (routine.id != next.id) ...[
                RoutineCard(routine, onTap: () => open(routine)),
                const SizedBox(height: 12),
              ],
          ],
        ],
      ],
    );
  }

  /// Asks about yesterday when it was planned or started and has no sets.
  Widget? _forgotten(BuildContext context, WidgetRef ref, DateTime yesterday) {
    if (_doneOn(yesterday).isNotEmpty) return null;
    final started = latest.where((w) => w.isOn(yesterday)).firstOrNull;
    final routine = _routineWith(started?.routineId ?? planned[yesterday]);
    if (routine == null) return null;
    final theme = Theme.of(context);

    Future<void> record() async {
      final id =
          started?.id ??
          await ref
              .read(workoutRepositoryProvider)
              ?.start(routineId: routine.id, day: yesterday);
      if (id != null && context.mounted) context.go(AppRoutes.workoutFor(id));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: _Card(
        children: [
          Text('¿Entrenaste ayer?', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            '${routine.name} quedó sin registrar.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: record,
            child: const Text('Registrar el de ayer'),
          ),
        ],
      ),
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
        message:
            'Una rutina es lo que haces en un día de gym. Usa unas ya listas o '
            'crea la tuya.',
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.go(AppRoutes.plans),
        child: const Text('Ver rutinas listas'),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => context.go(AppRoutes.createRoutine),
        child: const Text('Crear rutina'),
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
        WithMuscles(
          routine,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('En curso', style: theme.textTheme.bodyMedium),
              Text(
                routine?.name ?? 'Entrenamiento',
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: WorkoutProgressBar(done: done, total: total),
        ),
        const SizedBox(height: 8),
        Text(
          '$done de ${exerciseCount(total)}',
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

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainer,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}
