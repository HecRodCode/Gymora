import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/routine_plan.dart';
import 'routine_providers.dart';
import 'routine_text.dart';

/// Plans to start with. Using one adds its routines to the user's.
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(routinePlansProvider);

    return Scaffold(
      appBar: AppBar(),
      body: switch (plans) {
        AsyncValue(:final value?) => _plans(context, value),
        AsyncValue(hasError: true) => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'No se pudieron abrir los planes',
            message: 'Cierra la app y ábrela otra vez.',
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _plans(BuildContext context, List<RoutinePlan> plans) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, AppShell.endSpaceOf(context)),
      children: [
        Semantics(
          header: true,
          child: Text('Planes', style: theme.textTheme.headlineLarge),
        ),
        const SizedBox(height: 6),
        Text(
          'Son un punto de partida. Sus rutinas se agregan a las tuyas y '
          'puedes cambiarlas cuando quieras.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        for (final plan in plans) ...[
          PlanCard(plan),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class PlanCard extends ConsumerStatefulWidget {
  const PlanCard(this.plan, {super.key});

  final RoutinePlan plan;

  @override
  ConsumerState<PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends ConsumerState<PlanCard> {
  // Created once so that a double tap does not save it twice.
  late final _routines = widget.plan.createRoutines();

  void _use() {
    ref.read(routineRepositoryProvider)?.save(_routines);
    context.go(AppRoutes.calendar);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.plan.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(widget.plan.description, style: muted),
            for (final routine in _routines) ...[
              const SizedBox(height: 12),
              Text(
                routine.name,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              Text(routineSummary(routine), style: muted),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _use, child: const Text('Usar este plan')),
          ],
        ),
      ),
    );
  }
}
