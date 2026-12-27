import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/empty_state.dart';
import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../domain/routine.dart';
import '../domain/starter_plan.dart';
import 'routine_providers.dart';
import 'routine_text.dart';

/// The user's routines, or a way to get the first ones.
class RoutinesSection extends ConsumerWidget {
  const RoutinesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    // On a new phone the routines may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Mis rutinas',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 12),
        ...switch (routines) {
          AsyncValue(value: final routines?) when routines.isNotEmpty => [
            for (final routine in routines) ...[
              _RoutineCard(routine),
              const SizedBox(height: 12),
            ],
            const _CreateButton(),
          ],
          AsyncValue(hasValue: true) when !isLoading => const [
            _FirstRoutines(),
          ],
          AsyncValue(hasError: true) => const [
            EmptyState(
              title: 'No se pudieron abrir tus rutinas',
              message: 'Cierra la app y ábrela otra vez.',
            ),
          ],
          _ => const [
            Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        },
      ],
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton();

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => context.go(AppRoutes.createRoutine),
    icon: const Icon(Icons.add),
    label: const Text('Crear rutina'),
  );
}

class _FirstRoutines extends ConsumerStatefulWidget {
  const _FirstRoutines();

  @override
  ConsumerState<_FirstRoutines> createState() => _FirstRoutinesState();
}

class _FirstRoutinesState extends ConsumerState<_FirstRoutines> {
  // Created once so that a double tap does not save it twice.
  final _plan = createStarterPlan();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EmptyState(
          title: 'Empieza con un plan',
          message:
              'Son 4 días para principiantes. Después puedes cambiar los '
              'ejercicios, las series y las repeticiones.',
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => ref.read(routineRepositoryProvider)?.save(_plan),
          child: const Text('Usar el plan de 4 días'),
        ),
        const SizedBox(height: 12),
        const _CreateButton(),
      ],
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  const _RoutineCard(this.routine);

  static const _thumbnail = 40.0;
  static const _maxThumbnails = 6;

  final Routine routine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final pictures = [
      for (final RoutineExercise(:exerciseId) in routine.exercises)
        ?catalog
            ?.familyOf(exerciseId)
            ?.methodFor(exerciseId)
            .exercise
            .illustrations
            .lastOrNull,
    ];

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(AppRoutes.routineFor(routine.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                routine.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                routineSummary(routine),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (pictures.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final path in pictures.take(_maxThumbnails))
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ExerciseIllustration(
                          path: path,
                          size: _thumbnail,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
