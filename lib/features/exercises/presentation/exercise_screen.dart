import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/exercise_family.dart';
import '../domain/muscle.dart';
import 'exercise_providers.dart';
import 'movement_player.dart';
import 'position_guide.dart';

/// How to do one exercise, with every method there is for it.
class ExerciseScreen extends ConsumerWidget {
  const ExerciseScreen({super.key, required this.id});

  /// The exercise that is selected when the screen opens.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(exerciseCatalogProvider);
    final family = catalog.value?.familyOf(id);

    return Scaffold(
      appBar: AppBar(),
      body: switch ((family, catalog.isLoading)) {
        (final family?, _) => _Family(family, initialId: id),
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

class _Family extends StatefulWidget {
  const _Family(this.family, {required this.initialId});

  final ExerciseFamily family;
  final String initialId;

  @override
  State<_Family> createState() => _FamilyState();
}

class _FamilyState extends State<_Family> {
  late ExerciseMethod _method = widget.family.methods.firstWhere(
    (method) => method.exercise.id == widget.initialId,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final methods = widget.family.methods;
    final exercise = _method.exercise;
    final equipment = exercise.equipment.label;
    final details = [
      // The selected method may already say it.
      if (methods.length == 1 || _method.label != equipment) equipment,
      if (exercise.perSide) 'repeticiones por lado',
      if (exercise.tracksTime) 'se mide en segundos',
    ].join(' · ');

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, AppShell.endSpaceOf(context)),
      children: [
        Semantics(
          header: true,
          child: Text(widget.family.name, style: theme.textTheme.headlineLarge),
        ),
        if (details.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(details, style: muted),
        ],
        if (methods.length > 1) ...[
          const SizedBox(height: 16),
          Text('Método', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final method in methods)
                ChoiceChip(
                  label: Text(method.label),
                  selected: method == _method,
                  onSelected: (_) => setState(() => _method = method),
                ),
            ],
          ),
        ],
        if (exercise.illustrations.isNotEmpty) ...[
          const SizedBox(height: 16),
          MovementPlayer(
            key: ValueKey(exercise.id),
            illustrations: exercise.illustrations,
          ),
        ],
        if (exercise.position.isNotEmpty) ...[
          const _Title('Posición'),
          PositionGuide(exercise.position),
        ],
        const _Title('Músculos que trabaja'),
        _Muscles(exercise.primaryMuscles, main: true),
        if (exercise.secondaryMuscles.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('También ayudan', style: muted),
          const SizedBox(height: 8),
          _Muscles(exercise.secondaryMuscles),
        ],
        // The pictures already explain it: the text is there for the details.
        if (exercise.steps.isNotEmpty && exercise.position.isEmpty) ...[
          const _Title('Cómo se hace'),
          _Steps(exercise.steps),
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
        if (exercise.steps.isNotEmpty && exercise.position.isNotEmpty) ...[
          const SizedBox(height: 12),
          ExpansionTile(
            key: ValueKey('steps ${exercise.id}'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            shape: const Border(),
            title: Text(
              'Explicación completa',
              style: theme.textTheme.headlineSmall,
            ),
            children: [_Steps(exercise.steps)],
          ),
        ],
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps(this.steps);

  final List<String> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, step) in steps.indexed)
        _Line(
          marker: Text(
            '${index + 1}',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(height: 1),
          ),
          text: step,
        ),
    ],
  );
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
