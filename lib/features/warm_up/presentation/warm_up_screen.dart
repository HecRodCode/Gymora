import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_providers.dart';
import '../domain/warm_up.dart';
import 'warm_up_providers.dart';

/// What to do before a routine, to look at once and leave the phone.
class WarmUpScreen extends ConsumerWidget {
  const WarmUpScreen({super.key, required this.routineId});

  final String routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider).value;
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final warmUp = ref.watch(warmUpProvider).value;
    final routine = routines?.where((r) => r.id == routineId).firstOrNull;

    return Scaffold(
      appBar: AppBar(),
      body: switch ((routines, routine, catalog, warmUp)) {
        (_, final routine?, final catalog?, final warmUp?) => _steps(context, [
          ...warmUp.stepsFor(routine, catalog),
          ?_lightSet(routine, catalog),
        ]),
        (_?, null, _, _) => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Rutina no encontrada',
            message: 'En Calendario están las que tienes.',
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  static WarmUpStep? _lightSet(Routine routine, ExerciseCatalog catalog) {
    final exercise = lightSetOf(routine, catalog);
    if (exercise == null) return null;
    return WarmUpStep(
      name: catalog.familyOf(exercise.id)!.name,
      amount: _lightAmount(exercise),
      text: 'Es para practicar, no para cansarte. Después empiezas.',
      pictures: exercise.illustrations,
    );
  }

  static String _lightAmount(Exercise exercise) => [
    exercise.perSide ? '10 por lado' : '10 veces',
    // The bar alone may already be more than half.
    exercise.equipment == Equipment.barbell
        ? 'con la barra sola'
        : 'con la mitad del peso',
  ].join(' ');

  Widget _steps(BuildContext context, List<WarmUpStep> steps) => ListView(
    padding: EdgeInsets.fromLTRB(20, 0, 20, AppShell.endSpaceOf(context)),
    children: [
      Semantics(
        header: true,
        child: Text(
          'Calentamiento',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
      ),
      for (final (index, step) in steps.indexed) ...[
        const SizedBox(height: 24),
        _Step(step, number: index + 1),
      ],
    ],
  );
}

class _Step extends StatelessWidget {
  const _Step(this.step, {required this.number});

  final WarmUpStep step;
  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            '$number. ${step.name}',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          step.amount,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Row(
            spacing: 2,
            children: [
              for (final picture in step.pictures)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ExerciseIllustration(path: picture),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          step.text,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
