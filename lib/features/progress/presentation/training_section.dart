import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/charts/chart_panel.dart';
import '../../../core/day.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../calendar/presentation/plan_providers.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../exercises/presentation/exercise_thumbnail.dart';
import '../domain/training_progress.dart';
import 'progress_card.dart';
import 'progress_providers.dart';
import 'progress_text.dart';

/// How often the user trains and how each exercise is going.
class TrainingSection extends ConsumerWidget {
  const TrainingSection({super.key, required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workouts = ref.watch(yearWorkoutsProvider(today));
    final weeks = trainedWeeks(workouts.value ?? const [], today: today);
    final exercises =
        ref.watch(exerciseProgressProvider(today)).value ?? const [];

    if (weeks.isEmpty) {
      return workouts.hasValue
          ? const EmptyState(
              title: 'Tus entrenos',
              message:
                  'Se llena solo cuando entrenas: cuántos días vas y cuánto '
                  'peso levantas.',
            )
          : const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            );
    }

    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title('Días de gym'),
        ProgressCard(
          child: _DaysChart(weeks: weeks, today: today),
        ),
        const SizedBox(height: 24),
        title('Mis ejercicios'),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final progress in exercises) _ExerciseRow(progress),
            ],
          ),
        ),
      ],
    );
  }
}

class _DaysChart extends ConsumerWidget {
  const _DaysChart({required this.weeks, required this.today});

  /// The columns fill the chart when the user trains this many days.
  static const _fullWeek = 4.0;

  final List<TrainedWeek> weeks;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planned = ref.watch(
      plannedProvider((
        from: weeks.first.monday,
        to: weeks.last.monday.plusDays(DateTime.daysPerWeek - 1),
      )),
    );
    String captionOf(DateTime monday) {
      final count = (planned.value ?? const {}).keys
          .where((day) => day.startOfWeek == monday)
          .length;
      final week = weekText(monday, today: today);
      return count == 0 ? week : '$week · Planeaste $count';
    }

    return ChartPanel.bars(
      values: [
        for (final (:monday, :days) in weeks)
          ChartValue(
            value: days.toDouble(),
            mark: '$days',
            title: days == 1 ? '1 día' : '$days días',
            caption: captionOf(monday),
          ),
      ],
      minTop: _fullWeek,
      start: shortDay(weeks.first.monday),
      end: 'Esta semana',
    );
  }
}

class _ExerciseRow extends ConsumerWidget {
  const _ExerciseRow(this.progress);

  static const _maxBars = 6;
  static const _maxTextScale = 1.3;

  final ExerciseProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final id = progress.exerciseId;
    final family = ref.watch(exerciseCatalogProvider).value?.familyOf(id);
    final method = family?.methodFor(id);
    final amounts = progress.sessions.map(progress.bestOf).toList();
    final hasLargeText =
        MediaQuery.textScalerOf(context).scale(1) > _maxTextScale;

    return InkWell(
      onTap: () => context.go(AppRoutes.exerciseIn(AppRoutes.progress, id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Row(
          children: [
            ExerciseThumbnail(method?.exercise, size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    family?.name ?? 'Ejercicio no disponible',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    amountText(progress, method?.exercise, amounts.last),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (amounts.length > 1 && !hasLargeText) ...[
              const SizedBox(width: 12),
              MiniBars(
                amounts.sublist(
                  amounts.length > _maxBars ? amounts.length - _maxBars : 0,
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
