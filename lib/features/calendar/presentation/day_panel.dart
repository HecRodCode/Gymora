import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_card.dart';
import '../../routines/presentation/routine_picker_sheet.dart';
import '../../workouts/domain/workout.dart';
import '../../workouts/presentation/workout_providers.dart';
import '../../workouts/presentation/workout_summary_card.dart';
import 'day_text.dart';
import 'plan_providers.dart';

/// What was done or is planned on a day, and how to change it.
class DayPanel extends ConsumerWidget {
  const DayPanel({
    super.key,
    required this.day,
    required this.today,
    required this.workouts,
    required this.planned,
    required this.routines,
  });

  final DateTime day;
  final DateTime today;

  /// Those of the day, with or without sets.
  final List<Workout> workouts;

  /// Null when there is none.
  final Routine? planned;
  final List<Routine> routines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isToday = day == today;
    final isPast = day.isBefore(today);
    final done = [
      for (final workout in workouts)
        if (workout.sets.isNotEmpty) workout,
    ];

    void open(String id) => context.go(AppRoutes.calendarWorkoutFor(id));

    Future<void> record(Routine routine) async {
      // It may have been started and left empty.
      final started = workouts
          .where((w) => w.sets.isEmpty && w.routineId == routine.id)
          .firstOrNull;
      final id =
          started?.id ??
          await ref
              .read(workoutRepositoryProvider)
              ?.start(routineId: routine.id, day: isToday ? null : day);
      if (id != null && context.mounted) open(id);
    }

    Future<void> chooseDone() async {
      final choice = await RoutinePickerSheet.open(
        context,
        title: '¿Qué hiciste?',
        routines: routines,
      );
      if (choice?.routine case final routine? when context.mounted) {
        await record(routine);
      }
    }

    Future<void> plan() async {
      final choice = await RoutinePickerSheet.open(
        context,
        title: dayTitle(day),
        routines: routines,
        selectedId: planned?.id,
        canRest: true,
      );
      if (choice == null) return;
      await ref.read(planRepositoryProvider)?.save({day: choice.routine?.id});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            isToday ? 'Hoy' : dayTitle(day),
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 12),
        if (done.isNotEmpty)
          for (final workout in done) ...[
            WorkoutSummaryCard(
              workout: workout,
              routine: routines
                  .where((routine) => routine.id == workout.routineId)
                  .firstOrNull,
              label: workout.isActive(DateTime.now()) ? 'En curso' : 'Cumplido',
              onTap: () => open(workout.id),
            ),
            const SizedBox(height: 4),
          ]
        else if (planned case final planned?)
          RoutineCard(
            planned,
            onTap: () => context.go(
              AppRoutes.routineFor(AppRoutes.calendar, planned.id),
            ),
            action: isToday
                ? FilledButton(
                    onPressed: () => record(planned),
                    child: Text(workouts.isEmpty ? 'Empezar' : 'Continuar'),
                  )
                : isPast
                ? OutlinedButton(
                    onPressed: () => record(planned),
                    child: const Text('Sí lo hice, registrar'),
                  )
                : null,
          )
        else
          Text(
            isPast
                ? 'No hay nada registrado.'
                : isToday
                ? 'No tienes nada planeado.'
                : 'Descanso.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (routines.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: isPast
                ? TextButton.icon(
                    onPressed: chooseDone,
                    icon: const Icon(Icons.add),
                    label: Text(
                      done.isEmpty && planned == null
                          ? 'Registrar entrenamiento'
                          : 'Registrar otra rutina',
                    ),
                  )
                : done.isEmpty
                ? TextButton.icon(
                    onPressed: plan,
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: Text(
                      planned == null ? 'Planear este día' : 'Cambiar',
                    ),
                  )
                : null,
          ),
      ],
    );
  }
}
