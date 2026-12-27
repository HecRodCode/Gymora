import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/widgets/now_builder.dart';
import '../../core/widgets/tab_page.dart';
import '../routines/presentation/routines_section.dart';
import 'presentation/training_calendar.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) => NowBuilder(
    builder: (context, now) => TabPage(
      title: 'Calendario',
      margin: TabPage.headerMargin - TrainingCalendar.inset,
      children: [
        TrainingCalendar(today: now.dateOnly),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: TrainingCalendar.inset),
          child: RoutinesSection(),
        ),
      ],
    ),
  );
}
