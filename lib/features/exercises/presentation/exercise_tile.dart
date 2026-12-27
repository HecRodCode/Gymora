import 'package:material_ui/material_ui.dart';

import '../domain/exercise_family.dart';
import 'exercise_illustration.dart';

class ExerciseTile extends StatelessWidget {
  const ExerciseTile({
    super.key,
    required this.family,
    required this.method,
    required this.onTap,
  });

  static const _thumbnail = 68.0;

  final ExerciseFamily family;

  /// The method whose picture is shown.
  final ExerciseMethod method;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exercise = method.exercise;
    final muscles = exercise.primaryMuscles.map((m) => m.label).join(', ');
    final methods = family.methods.map((m) => m.label).join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            if (exercise.illustrations case [..., final last]) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ExerciseIllustration(path: last, size: _thumbnail),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    family.name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    muscles,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    methods,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
