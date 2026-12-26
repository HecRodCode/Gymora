import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tab_page.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPage(
      title: 'Calendario',
      children: [
        EmptyState(
          title: 'Semana sin planear',
          message: 'Aquí vas a planear tus 4 días y ver cuáles cumpliste.',
        ),
      ],
    );
  }
}
