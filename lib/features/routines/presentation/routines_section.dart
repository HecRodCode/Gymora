import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/empty_state.dart';
import 'routine_card.dart';
import 'routine_providers.dart';

/// The user's routines and the ways to get more.
class RoutinesSection extends ConsumerWidget {
  const RoutinesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    // On a new phone the routines may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (routines) {
        AsyncValue(value: final routines?) when routines.isNotEmpty => [
          const _MoreRoutines(),
          const SizedBox(height: 24),
          Text(
            'Toca una para ver o cambiar sus ejercicios.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final routine in routines) ...[
            RoutineCard(
              routine,
              onTap: () => context.go(
                AppRoutes.routineFor(AppRoutes.calendar, routine.id),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        AsyncValue(hasValue: true) when !isLoading => const [
          EmptyState(
            title: 'Aún no tienes rutinas',
            message:
                'Una rutina es lo que haces en un día de gym: sus ejercicios, '
                'series y repeticiones.',
          ),
          SizedBox(height: 12),
          _MoreRoutines(),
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
    );
  }
}

class _MoreRoutines extends StatelessWidget {
  const _MoreRoutines();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (icon, title, subtitle, route) in const [
            (
              Icons.checklist,
              'Rutinas listas',
              '¿No sabes qué hacer? Elige cuántos días vas al gym.',
              AppRoutes.plans,
            ),
            (
              Icons.add,
              'Crear rutina',
              'Elige tú los ejercicios.',
              AppRoutes.createRoutine,
            ),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(route),
            ),
        ],
      ),
    );
  }
}
