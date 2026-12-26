import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tab_page.dart';

class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPage(
      title: 'Ejercicios',
      children: [
        EmptyState(
          title: 'Catálogo vacío',
          message: 'Aquí vas a ver cómo se hace cada ejercicio de tu rutina.',
        ),
      ],
    );
  }
}
