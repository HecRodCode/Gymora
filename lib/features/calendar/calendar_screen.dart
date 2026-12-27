import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tab_page.dart';
import '../routines/presentation/routines_section.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPage(
      title: 'Calendario',
      children: [
        RoutinesSection(),
        SizedBox(height: 24),
        EmptyState(
          title: 'Semana sin planear',
          message:
              'Aquí vas a planear tus entrenamientos y ver cuáles cumpliste.',
        ),
      ],
    );
  }
}
