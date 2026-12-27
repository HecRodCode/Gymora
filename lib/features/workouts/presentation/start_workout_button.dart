import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import 'workout_providers.dart';

/// Starts a workout of a routine and opens it in Today.
class StartWorkoutButton extends ConsumerWidget {
  const StartWorkoutButton({
    super.key,
    required this.routineId,
    this.isMain = true,
  });

  final String routineId;

  /// Whether it is what the user is expected to do today.
  final bool isMain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> start() async {
      final id = await ref
          .read(workoutRepositoryProvider)
          ?.start(routineId: routineId);
      if (id != null && context.mounted) context.go(AppRoutes.workoutFor(id));
    }

    return isMain
        ? FilledButton(onPressed: start, child: const Text('Empezar'))
        : OutlinedButton(onPressed: start, child: const Text('Empezar ahora'));
  }
}
