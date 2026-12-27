import 'package:material_ui/material_ui.dart';

import '../domain/routine.dart';
import 'routine_text.dart';
import 'with_muscles.dart';

/// A routine at a glance. Opens what it includes.
class RoutineCard extends StatelessWidget {
  const RoutineCard(
    this.routine, {
    super.key,
    required this.onTap,
    this.action,
  });

  final Routine routine;
  final VoidCallback onTap;

  /// Such as a button to start it.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: action == null
              ? const EdgeInsets.fromLTRB(16, 16, 8, 16)
              : const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: WithMuscles(routine, child: RoutineLabel(routine)),
                  ),
                  if (action == null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              if (action case final action?) ...[
                const SizedBox(height: 16),
                action,
                const SizedBox(height: 4),
                TextButton(
                  onPressed: onTap,
                  child: const Text('Ver ejercicios'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The name of a routine and how long it is.
class RoutineLabel extends StatelessWidget {
  const RoutineLabel(this.routine, {super.key});

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          routine.name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          routineSummary(routine),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
