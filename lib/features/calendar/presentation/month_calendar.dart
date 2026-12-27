import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/theme/app_colors.dart';
import 'day_text.dart';

/// A month with the days that were planned and the ones that were done.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.done,
    required this.planned,
    required this.onSelected,
    required this.onMonthChanged,
  });

  /// Its first day.
  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final Set<DateTime> done;
  final Set<DateTime> planned;
  final ValueChanged<DateTime> onSelected;
  final ValueChanged<DateTime> onMonthChanged;

  static const _week = DateTime.daysPerWeek;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final before = month.weekday - DateTime.monday;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((before + days) / _week).ceil();

    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  monthTitle(month),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ),
            for (final (name, icon, change) in const [
              ('Mes anterior', Icons.chevron_left, -1),
              ('Mes siguiente', Icons.chevron_right, 1),
            ])
              IconButton(
                tooltip: name,
                icon: Icon(icon),
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month + change)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var day = 1; day <= _week; day++)
                Expanded(
                  child: Text(
                    weekdayLetter(day),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var i = row * _week; i < (row + 1) * _week; i++)
                Expanded(
                  child: i < before || i >= before + days
                      ? const SizedBox.shrink()
                      : _day(month.plusDays(i - before)),
                ),
            ],
          ),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: _Legend('Cumplido', isDone: true)),
            SizedBox(width: 20),
            Flexible(child: _Legend('Planeado', isDone: false)),
          ],
        ),
      ],
    );
  }

  Widget _day(DateTime day) => _DayCell(
    key: ValueKey(day),
    day: day,
    isToday: day == today,
    isPast: day.isBefore(today),
    isSelected: day == selected,
    isDone: done.contains(day),
    isPlanned: planned.contains(day),
    onTap: () => onSelected(day),
  );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.isSelected,
    required this.isDone,
    required this.isPlanned,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final bool isPast;
  final bool isSelected;
  final bool isDone;
  final bool isPlanned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      label: [
        dayTitle(day),
        if (isToday) 'hoy',
        if (isDone) 'cumplido' else if (isPlanned) 'planeado',
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isSelected
            ? colors.onSurface.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: _Mark(
                size: 36,
                isDone: isDone,
                ring: !isPlanned
                    ? null
                    : isPast
                    ? colors.outline
                    : colors.primary,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day.day}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: isDone ? AppColors.ink : colors.onSurface,
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filled when it was done, a ring when it was only planned.
class _Mark extends StatelessWidget {
  const _Mark({
    required this.size,
    required this.isDone,
    required this.ring,
    this.child,
  });

  final double size;
  final bool isDone;
  final Color? ring;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: isDone ? AppColors.yellow : null,
      border: switch (ring) {
        final ring? when !isDone => Border.all(color: ring, width: 2),
        _ => null,
      },
    ),
    child: child,
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.text, {required this.isDone});

  final String text;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Mark(size: 14, isDone: isDone, ring: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
