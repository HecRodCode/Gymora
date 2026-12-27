import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/tab_page.dart';
import 'exercise_browser.dart';

class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ExerciseBrowser(
      header: const TabHeader(title: 'Ejercicios'),
      onSelected: (method) =>
          context.go(AppRoutes.exerciseFor(method.exercise.id)),
    );
  }
}
