import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../routines/domain/routine.dart';
import 'warm_up_providers.dart';

/// Opens what to do before [routine]. There is nothing to mark.
class WarmUpCard extends ConsumerWidget {
  const WarmUpCard(this.routine, {super.key});

  static const _size = 60.0;

  final Routine routine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final warmUp = ref.watch(warmUpProvider).value;
    if (catalog == null || warmUp == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final steps = warmUp.stepsFor(routine, catalog);
    // A movement says more about the day than the cardio.
    final step = steps.elementAtOrNull(1) ?? steps.first;

    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(
          AppRoutes.warmUpIn(
            GoRouterState.of(context).matchedLocation,
            routine.id,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ExerciseIllustration(
                  path: step.pictures.last,
                  size: _size,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Calentamiento',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    Text(
                      'Unos 8 minutos',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
