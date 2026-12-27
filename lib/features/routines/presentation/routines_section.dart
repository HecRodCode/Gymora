import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/empty_state.dart';
import 'routine_card.dart';
import 'routine_providers.dart';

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
              RoutineCard(
                routine,
                onTap: () => context.go(AppRoutes.routineFor(routine.id)),
              ),
              const SizedBox(height: 12),
            ],
            const _CreateButton(),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => context.go(AppRoutes.plans),
              child: const Text('Ver planes'),
            ),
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

class _FirstRoutines extends StatelessWidget {
  const _FirstRoutines();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const EmptyState(
        title: 'Aún no tienes rutinas',
        message:
            'Empieza con un plan o crea una a tu gusto. Después puedes '
            'cambiar todo.',
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.go(AppRoutes.plans),
        child: const Text('Elegir un plan'),
      ),
      const SizedBox(height: 12),
      const _CreateButton(),
    ],
  );
}
