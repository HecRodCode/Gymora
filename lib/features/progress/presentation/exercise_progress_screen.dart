import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/charts/chart_panel.dart';
import '../../../core/day.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/now_builder.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../exercises/presentation/exercise_thumbnail.dart';
import '../../workouts/presentation/workout_text.dart';
import '../domain/training_progress.dart';
import 'progress_card.dart';
import 'progress_providers.dart';
import 'progress_text.dart';

/// What was lifted in an exercise, workout by workout.
class ExerciseProgressScreen extends ConsumerWidget {
  const ExerciseProgressScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(),
    body: NowBuilder(
      builder: (context, now) {
        final today = now.dateOnly;
        final exercises = ref.watch(exerciseProgressProvider(today));
        final progress = exercises.value
            ?.where((progress) => progress.exerciseId == id)
            .firstOrNull;
        if (progress != null) return _progress(context, ref, progress, today);
        return exercises.isLoading
            ? const Center(child: CircularProgressIndicator())
            : const Padding(
                padding: EdgeInsets.all(20),
                child: EmptyState(
                  title: 'Sin datos',
                  message: 'Aquí verás tu avance cuando hagas este ejercicio.',
                ),
              );
      },
    ),
  );

  Widget _progress(
    BuildContext context,
    WidgetRef ref,
    ExerciseProgress progress,
    DateTime today,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final family = ref.watch(exerciseCatalogProvider).value?.familyOf(id);
    final method = family?.methodFor(id);

    return ListView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, AppShell.endSpaceOf(context)),
      children: [
        Row(
          children: [
            ExerciseThumbnail(method?.exercise),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      family?.name ?? 'Ejercicio no disponible',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  if (method != null) Text(method.label, style: muted),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        ProgressCard(child: _chart(theme, progress, method?.exercise, today)),
        const SizedBox(height: 24),
        Text('Lo que hiciste', style: theme.textTheme.headlineSmall),
        for (final (:day, :sets) in progress.sessions.reversed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(setsText(sets, method?.exercise)),
            subtitle: Text(pastDayText(day, today: today), style: muted),
          ),
      ],
    );
  }

  Widget _chart(
    ThemeData theme,
    ExerciseProgress progress,
    Exercise? exercise,
    DateTime today,
  ) {
    final all = progress.sessions;
    final sessions = all.sublist(all.length > 8 ? all.length - 8 : 0);
    final amounts = sessions.map(progress.bestOf).toList();
    String textOf(double amount) => amountText(progress, exercise, amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartPanel.bars(
          values: [
            for (final (index, session) in sessions.indexed)
              ChartValue(
                value: amounts[index],
                mark: textOf(amounts[index]).split(' ').first,
                title: textOf(amounts[index]),
                caption: pastDayText(session.day, today: today),
              ),
          ],
          start: shortDay(sessions.first.day),
          end: shortDay(sessions.last.day),
        ),
        const SizedBox(height: 16),
        Text(
          sessions.length == 1
              ? 'Cuando lo hagas otra vez, aquí verás tu avance.'
              : changeText(
                  amounts.last - amounts.first,
                  amountText: textOf,
                  since: sessions.first.day,
                  today: today,
                ),
          style: theme.textTheme.bodyLarge,
        ),
        if (progress.isAssisted && progress.usesWeight)
          Text(
            'En esta máquina, bajar de peso es avanzar: te ayuda menos.',
            style: theme.textTheme.bodyLarge,
          ),
      ],
    );
  }
}
