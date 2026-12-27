import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/router/app_routes.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_providers.dart';
import '../../workouts/presentation/workout_providers.dart';
import 'day_panel.dart';
import 'month_calendar.dart';
import 'plan_providers.dart';

/// The month, and what happens on the selected day.
class TrainingCalendar extends ConsumerStatefulWidget {
  const TrainingCalendar({super.key, required this.today});

  /// How much wider the month is than the rest, so that each day is easy to
  /// touch on small phones.
  static const inset = 8.0;

  final DateTime today;

  @override
  ConsumerState<TrainingCalendar> createState() => _TrainingCalendarState();
}

class _TrainingCalendarState extends ConsumerState<TrainingCalendar> {
  /// How far to look for planned days.
  static const _daysAhead = 30;

  /// Null while it follows today.
  DateTime? _selected;
  late var _month = DateTime(widget.today.year, widget.today.month);

  @override
  Widget build(BuildContext context) {
    final routines = ref.watch(routinesProvider).value ?? const <Routine>[];

    final selected = _selected ?? widget.today;
    final days = (from: _month, to: DateTime(_month.year, _month.month + 1, 0));
    final planned = ref.watch(plannedProvider(days)).value ?? const {};
    final workouts = ref.watch(workoutsBetweenProvider(days)).value ?? const [];

    final next = ref.watch(
      plannedProvider((
        from: widget.today,
        to: widget.today.plusDays(_daysAhead),
      )),
    );
    final hasPlan = next.value?.isNotEmpty ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthCalendar(
          month: _month,
          today: widget.today,
          selected: selected,
          done: {
            for (final workout in workouts)
              if (workout.sets.isNotEmpty) workout.day,
          },
          planned: planned.keys.toSet(),
          onSelected: (day) => setState(() => _selected = day),
          onMonthChanged: (month) => setState(() {
            _month = month;
            // The panel always shows a day that is on screen.
            final isCurrent =
                month.year == widget.today.year &&
                month.month == widget.today.month;
            _selected = isCurrent ? null : month;
          }),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TrainingCalendar.inset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DayPanel(
                day: selected,
                today: widget.today,
                workouts: [
                  for (final workout in workouts)
                    if (workout.day == selected) workout,
                ],
                planned: routines
                    .where((routine) => routine.id == planned[selected])
                    .firstOrNull,
                routines: routines,
              ),
              if (routines.isNotEmpty) ...[
                const SizedBox(height: 12),
                if (hasPlan)
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.weekPlan),
                    icon: const Icon(Icons.event_repeat),
                    label: const Text('Planear la semana'),
                  )
                else ...[
                  Text(
                    'Elige qué rutina haces cada día de la semana y Hoy te la '
                    'muestra cuando toque.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => context.go(AppRoutes.weekPlan),
                    icon: const Icon(Icons.event_repeat),
                    label: const Text('Planear la semana'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
