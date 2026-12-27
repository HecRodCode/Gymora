import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/routine.dart';
import 'routine_exercise_tile.dart';
import 'routine_providers.dart';
import 'routine_text.dart';

/// What to do in one routine. Every exercise opens its guide.
class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final routine = routines.value?.where((r) => r.id == id).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (routine != null)
            IconButton(
              tooltip: 'Editar rutina',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.go(AppRoutes.editRoutineFor(id)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch ((routine, routines.isLoading)) {
        (final routine?, _) => _exercises(context, routine),
        (null, true) => const Center(child: CircularProgressIndicator()),
        _ => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Rutina no encontrada',
            message: 'Vuelve a Calendario para ver las que tienes.',
          ),
        ),
      },
    );
  }

  Widget _exercises(BuildContext context, Routine routine) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.only(bottom: AppShell.endSpaceOf(context)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(routine.name, style: theme.textTheme.headlineLarge),
              ),
              const SizedBox(height: 6),
              Text(
                routineSummary(routine),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (routine.exercises.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: EmptyState(
              title: 'Sin ejercicios',
              message: 'Toca el lápiz de arriba para agregarlos.',
            ),
          ),
        for (final exercise in routine.exercises)
          RoutineExerciseTile(
            exercise: exercise,
            onTap: () => context.go(
              AppRoutes.routineExerciseFor(routine.id, exercise.exerciseId),
            ),
          ),
      ],
    );
  }
}
