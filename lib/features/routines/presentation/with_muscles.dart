import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../exercises/domain/muscle.dart';
import '../../exercises/presentation/exercise_illustration.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../domain/routine.dart';
import '../domain/routine_muscles.dart';

/// Some text about a routine with pictures of the muscles it works at the side,
/// or below when there is no room.
class WithMuscles extends ConsumerWidget {
  const WithMuscles(
    this.routine, {
    super.key,
    this.isBelow = false,
    required this.child,
  });

  static const _size = 40.0;
  static const _maxTextScale = 1.3;

  /// Without pictures when null.
  final Routine? routine;
  final bool isBelow;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(exerciseCatalogProvider).value;
    final muscles = switch ((routine, catalog)) {
      (final routine?, final catalog?) => mainMuscles(routine, catalog),
      _ => const <MuscleGroup>[],
    };
    if (muscles.isEmpty) return child;

    final pictures = Semantics(
      label: muscles.map((muscle) => muscle.label).join(', '),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          for (final muscle in muscles)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ExerciseIllustration(path: muscle.picture, size: _size),
            ),
        ],
      ),
    );
    final hasLargeText =
        MediaQuery.textScalerOf(context).scale(1) > _maxTextScale;
    if (isBelow || hasLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [child, pictures],
      );
    }
    return Row(
      spacing: 12,
      children: [
        Expanded(child: child),
        pictures,
      ],
    );
  }
}
