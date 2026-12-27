import 'package:material_ui/material_ui.dart';

import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_browser.dart';

/// Lets the user choose an exercise from the catalog.
class ExercisePickerScreen extends StatelessWidget {
  const ExercisePickerScreen({super.key});

  static Future<Exercise?> open(BuildContext context) =>
      Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) => const ExercisePickerScreen(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar ejercicio')),
      body: ExerciseBrowser(
        onSelected: (method) => Navigator.of(context).pop(method.exercise),
      ),
    );
  }
}
