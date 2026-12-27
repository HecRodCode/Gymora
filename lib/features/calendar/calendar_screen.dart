import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/widgets/now_builder.dart';
import '../../core/widgets/tab_page.dart';
import '../routines/presentation/routine_providers.dart';
import '../routines/presentation/routines_section.dart';
import '../workouts/presentation/workout_providers.dart';
import 'presentation/training_calendar.dart';

/// The days on one side and the routines to fill them on the other.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

enum _Section { days, routines }

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  var _section = _Section.days;

  @override
  Widget build(BuildContext context) {
    // The days make no sense until there is something to put in them.
    final hasDays =
        (ref.watch(routinesProvider).value?.isNotEmpty ?? false) ||
        (ref.watch(latestWorkoutsProvider).value?.isNotEmpty ?? false);

    return NowBuilder(
      builder: (context, now) => TabPage(
        title: 'Calendario',
        margin: TabPage.headerMargin - TrainingCalendar.inset,
        children: [
          if (hasDays)
            _inset(
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: SegmentedButton(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _Section.days,
                      label: Text('Mis días'),
                    ),
                    ButtonSegment(
                      value: _Section.routines,
                      label: Text('Mis rutinas'),
                    ),
                  ],
                  selected: {_section},
                  onSelectionChanged: (selected) =>
                      setState(() => _section = selected.single),
                ),
              ),
            ),
          if (hasDays && _section == _Section.days)
            TrainingCalendar(today: now.dateOnly)
          else
            _inset(const RoutinesSection()),
        ],
      ),
    );
  }

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: TrainingCalendar.inset),
    child: child,
  );
}
