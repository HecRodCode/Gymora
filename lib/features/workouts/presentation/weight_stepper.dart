import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/weight_text.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/weight_steps.dart';
import '../domain/workout.dart';

/// The weight of an exercise, big enough to read it from the bench.
class WeightStepper extends StatelessWidget {
  const WeightStepper({
    super.key,
    required this.name,
    required this.exercise,
    required this.kg,
    required this.next,
    required this.step,
    required this.onChanged,
    required this.onType,
  });

  /// Tells apart the buttons of each exercise.
  final String name;
  final Exercise? exercise;

  /// Null when it is unknown.
  final double? kg;

  /// The one to try, which stands out until it is reached. Null when it is not
  /// time for it.
  final double? next;

  /// Kilos that each button changes, or null for the usual ones.
  final double? step;
  final ValueChanged<double> onChanged;
  final VoidCallback onType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final equipment = exercise?.equipment;
    final (kg, next) = (this.kg, this.next);

    return Row(
      children: [
        _button(
          tooltip: 'Menos peso: $name',
          icon: Icons.remove,
          isNext: kg != null && next != null && next < kg,
          onPressed: kg == null || kg == 0
              ? null
              : () => onChanged(lessWeight(kg, equipment, step: step)),
        ),
        Expanded(
          child: Semantics(
            button: true,
            label: 'Escribir el peso: $name',
            child: InkWell(
              onTap: onType,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      switch (kg) {
                        null => 'Pon el peso',
                        final kg when exercise?.isAssisted ?? false =>
                          '${weightText(kg)} kg de ayuda',
                        final kg => '${weightText(kg)} kg',
                      },
                      style: kg == null
                          ? theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            )
                          : theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        _button(
          tooltip: 'Más peso: $name',
          icon: Icons.add,
          isNext: kg != null && next != null && next > kg,
          onPressed: kg == WorkoutSet.maxWeightKg
              ? null
              : () => onChanged(moreWeight(kg, equipment, step: step)),
        ),
      ],
    );
  }

  Widget _button({
    required String tooltip,
    required IconData icon,
    required bool isNext,
    required VoidCallback? onPressed,
  }) => IconButton.outlined(
    tooltip: tooltip,
    icon: Icon(icon),
    onPressed: onPressed,
    style: isNext
        ? IconButton.styleFrom(
            backgroundColor: AppColors.yellow,
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.yellow),
          )
        : null,
  );
}
