import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/exercise.dart';
import '../domain/muscle.dart';
import 'exercise_providers.dart';
import 'movement_player.dart';

/// How to do one exercise.
class ExerciseScreen extends ConsumerWidget {
  const ExerciseScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(exerciseCatalogProvider);
    final exercise = catalog.value?.where((e) => e.id == id).firstOrNull;

    return Scaffold(
      appBar: AppBar(),
      body: switch ((exercise, catalog.isLoading)) {
        (final exercise?, _) => _Guide(exercise),
        (null, true) => const Center(child: CircularProgressIndicator()),
        _ => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Ejercicio no encontrado',
            message: 'Vuelve al catálogo y búscalo por su nombre.',
          ),
        ),
      },
    );
  }
}

class _Guide extends StatelessWidget {
  const _Guide(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Semantics(
          header: true,
          child: Text(exercise.name, style: theme.textTheme.headlineLarge),
        ),
        const SizedBox(height: 6),
        Text(
          [
            exercise.equipment.label,
            if (exercise.perSide) 'repeticiones por lado',
            if (exercise.tracksTime) 'se mide en segundos',
          ].join(' · '),
          style: muted,
        ),
        if (exercise.illustrations.isNotEmpty) ...[
          const SizedBox(height: 20),
          MovementPlayer(illustrations: exercise.illustrations),
        ],
        const _Title('Músculos que trabaja'),
        _Muscles(exercise.primaryMuscles, main: true),
        if (exercise.secondaryMuscles.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('También ayudan', style: muted),
          const SizedBox(height: 8),
          _Muscles(exercise.secondaryMuscles),
        ],
        if (exercise.steps.isNotEmpty) ...[
          const _Title('Cómo se hace'),
          for (final (index, step) in exercise.steps.indexed)
            _Line(
              marker: Text(
                '${index + 1}',
                style: theme.textTheme.headlineSmall?.copyWith(height: 1),
              ),
              text: step,
            ),
        ],
        if (exercise.mistakes.isNotEmpty) ...[
          const _Title('Errores comunes'),
          for (final mistake in exercise.mistakes)
            _Line(
              marker: Icon(
                Icons.close,
                size: 22,
                color: theme.colorScheme.error,
              ),
              text: mistake,
            ),
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 12),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );
}

class _Muscles extends StatelessWidget {
  const _Muscles(this.muscles, {this.main = false});

  final List<Muscle> muscles;

  /// Main muscles use the same yellow as in the pictures.
  final bool main;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final muscle in muscles)
          DecoratedBox(
            decoration: BoxDecoration(
              color: main
                  ? AppColors.yellow
                  : theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                muscle.label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: main ? AppColors.ink : null,
                  fontWeight: main ? FontWeight.w600 : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.marker, required this.text});

  final Widget marker;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 32),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: marker,
          ),
        ),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    ),
  );
}
