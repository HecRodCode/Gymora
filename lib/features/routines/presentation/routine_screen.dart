import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../warm_up/presentation/warm_up_card.dart';
import '../../workouts/presentation/training_settings_provider.dart';
import '../domain/routine.dart';
import 'routine_exercise_tile.dart';
import 'routine_providers.dart';
import 'routine_text.dart';

/// What to do in one routine. Every exercise opens its guide.
class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key, required this.id, this.action});

  final String id;

  /// Such as a button to start it.
  final Widget? action;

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
              onPressed: () => context.go(
                AppRoutes.editRoutineFor(
                  GoRouterState.of(context).matchedLocation,
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch ((routine, routines.isLoading)) {
        (final routine?, _) => _exercises(
          context,
          routine,
          showsWarmUp: ref.watch(
            trainingSettingsProvider.select((s) => s.showsWarmUp),
          ),
        ),
        (null, true) => const Center(child: CircularProgressIndicator()),
        _ => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Rutina no encontrada',
            message: 'En Calendario están las que tienes.',
          ),
        ),
      },
    );
  }

  Widget _exercises(
    BuildContext context,
    Routine routine, {
    required bool showsWarmUp,
  }) {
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
              if (action case final action?) ...[
                const SizedBox(height: 16),
                action,
              ],
              if (showsWarmUp && routine.exercises.isNotEmpty) ...[
                const SizedBox(height: 16),
                WarmUpCard(routine),
              ],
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
              AppRoutes.exerciseIn(
                GoRouterState.of(context).matchedLocation,
                exercise.exerciseId,
              ),
            ),
          ),
      ],
    );
  }
}
