import 'package:material_ui/material_ui.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/tab_page.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabPage(
      title: 'Progreso',
      children: [
        EmptyState(
          title: 'Todavía no hay datos',
          message: 'Aquí vas a ver tu peso, tus fotos del mes y tus gráficas.',
        ),
      ],
    );
  }
}
