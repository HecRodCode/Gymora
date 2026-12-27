import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../calendar/domain/week_plan.dart';
import '../../calendar/presentation/day_routine.dart';
import '../domain/routine_plan.dart';
import 'routine_providers.dart';

/// Weeks of routines to start with. Using one copies them to the user's.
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
            title: 'No se pudieron abrir',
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
          child: Text('Rutinas listas', style: theme.textTheme.headlineLarge),
        ),
        const SizedBox(height: 6),
        Text(
          '¿Cuántos días vas al gym? Elige una semana. Después puedes '
          'cambiarla.',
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

  Future<void> _use({required bool isFirst}) async {
    await ref.read(routineRepositoryProvider)?.save(_routines);
    // With the first routines, the next step is to give each one its day.
    if (mounted) context.go(isFirst ? AppRoutes.weekPlan : AppRoutes.calendar);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final week = suggestedWeek(_routines);
    final mine = ref
        .watch(routinesProvider)
        .value
        ?.map((routine) => routine.name)
        .toSet();
    final hasThem =
        mine?.containsAll(_routines.map((routine) => routine.name)) ?? false;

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
            for (final routine in _routines)
              for (final MapEntry(key: weekday, value: id) in week.entries)
                if (id == routine.id) ...[
                  const SizedBox(height: 16),
                  DayRoutine(weekday: weekday, routine: routine),
                ],
            const SizedBox(height: 20),
            if (hasThem)
              Row(
                spacing: 8,
                children: [
                  const Icon(Icons.check),
                  Expanded(
                    child: Text(
                      'Ya está en Mis rutinas',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              )
            else
              FilledButton(
                onPressed: mine == null
                    ? null
                    : () => _use(isFirst: mine.isEmpty),
                child: const Text('Usar esta semana'),
              ),
          ],
        ),
      ),
    );
  }
}
