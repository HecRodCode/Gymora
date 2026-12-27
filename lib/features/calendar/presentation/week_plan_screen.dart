import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/widgets/empty_state.dart';
import '../../routines/domain/routine.dart';
import '../../routines/presentation/routine_picker_sheet.dart';
import '../../routines/presentation/routine_providers.dart';
import '../domain/week_plan.dart';
import 'day_text.dart';
import 'plan_providers.dart';

/// Chooses the routine of each weekday, once or for the next months.
class WeekPlanScreen extends ConsumerStatefulWidget {
  const WeekPlanScreen({super.key});

  @override
  ConsumerState<WeekPlanScreen> createState() => _WeekPlanScreenState();
}

class _WeekPlanScreenState extends ConsumerState<WeekPlanScreen> {
  // Every weekday comes once in the next seven days.
  final _today = DateTime.now().dateOnly;
  late final _nextDays = (from: _today, to: _today.plusDays(6));

  @override
  Widget build(BuildContext context) {
    final routines = ref.watch(routinesProvider).value;
    final planned = ref.watch(plannedProvider(_nextDays)).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Planear la semana')),
      body: switch ((routines, planned)) {
        (final routines?, _) when routines.isEmpty => const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyState(
            title: 'Aún no tienes rutinas',
            message: 'Crea una o elige un plan en Calendario.',
          ),
        ),
        (final routines?, final planned?) => _WeekPlanForm(
          today: _today,
          routines: routines,
          planned: planned,
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _WeekPlanForm extends ConsumerStatefulWidget {
  const _WeekPlanForm({
    required this.today,
    required this.routines,
    required this.planned,
  });

  final DateTime today;
  final List<Routine> routines;
  final Map<DateTime, String> planned;

  @override
  ConsumerState<_WeekPlanForm> createState() => _WeekPlanFormState();
}

class _WeekPlanFormState extends ConsumerState<_WeekPlanForm> {
  static const _weeks = 12;

  late final bool _isSuggestion = widget.planned.isEmpty;
  late final WeekPlan _week = _isSuggestion
      ? suggestedWeek(widget.routines)
      : {
          for (final MapEntry(key: day, value: routineId)
              in widget.planned.entries)
            day.weekday: routineId,
        };
  bool _repeats = true;

  Routine? _routineOf(int weekday) => widget.routines
      .where((routine) => routine.id == _week[weekday])
      .firstOrNull;

  Future<void> _choose(int weekday) async {
    final choice = await RoutinePickerSheet.open(
      context,
      title: weekdayTitle(weekday),
      routines: widget.routines,
      selectedId: _routineOf(weekday)?.id,
      canRest: true,
    );
    if (choice == null || !mounted) return;
    setState(() {
      if (choice.routine case final routine?) {
        _week[weekday] = routine.id;
      } else {
        _week.remove(weekday);
      }
    });
  }

  void _save() {
    ref
        .read(planRepositoryProvider)
        ?.save(
          repeatWeek(_week, from: widget.today, weeks: _repeats ? _weeks : 1),
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Text(
                _isSuggestion
                    ? 'Esta es una propuesta con tus rutinas. Toca un día para '
                          'cambiarlo.'
                    : 'Toca un día para cambiarlo.',
                style: muted,
              ),
              const SizedBox(height: 16),
              Material(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var day = 1; day <= DateTime.daysPerWeek; day++)
                      _dayTile(theme, day),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repetir cada semana'),
                subtitle: Text(
                  _repeats
                      ? 'Se planean $_weeks semanas. Después puedes cambiar '
                            'cualquier día.'
                      : 'Solo se planean los próximos 7 días.',
                  style: muted,
                ),
                value: _repeats,
                onChanged: (repeats) => setState(() => _repeats = repeats),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton(
              onPressed: _save,
              child: const Text('Guardar plan'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dayTile(ThemeData theme, int weekday) {
    final routine = _routineOf(weekday);
    return ListTile(
      title: Text(weekdayTitle(weekday)),
      subtitle: Text(
        routine?.name ?? 'Descanso',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: routine == null
              ? theme.colorScheme.onSurfaceVariant
              : theme.colorScheme.onSurface,
          fontWeight: routine == null ? null : FontWeight.w600,
        ),
      ),
      trailing: const Icon(Icons.expand_more),
      onTap: () => _choose(weekday),
    );
  }
}
