import 'package:material_ui/material_ui.dart';

import '../../routines/domain/routine.dart';
import '../../routines/presentation/with_muscles.dart';
import 'day_text.dart';

/// What to do on a weekday, such as "Lunes, Pecho y tríceps".
class DayRoutine extends StatelessWidget {
  const DayRoutine({super.key, required this.weekday, required this.routine});

  final int weekday;

  /// Null is to rest.
  final Routine? routine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRest = routine == null;
    return WithMuscles(
      routine,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(weekdayTitle(weekday), style: theme.textTheme.bodyLarge),
          Text(
            routine?.name ?? 'Descanso',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isRest
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
              fontWeight: isRest ? null : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
