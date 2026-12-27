import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/charts/chart_panel.dart';
import '../../../core/day.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/weight_text.dart';
import '../../../core/widgets/empty_state.dart';
import '../domain/body_weight.dart';
import 'progress_card.dart';
import 'progress_providers.dart';
import 'progress_text.dart';
import 'weight_sheet.dart';
import 'weight_tile.dart';

/// How the weight of the user changes from week to week.
class WeightSection extends ConsumerWidget {
  const WeightSection({super.key, required this.today});

  static const _latestCount = 3;

  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weights = ref.watch(bodyWeightsProvider);
    // On a new phone they may still be on their way.
    final isLoading = ref.watch(syncProvider) == SyncStatus.loading;

    final button = FilledButton.icon(
      onPressed: () => recordWeight(context, ref),
      icon: const Icon(Icons.add),
      label: const Text('Anotar peso'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (weights) {
        AsyncValue(value: final weights?) when weights.isNotEmpty => [
          ProgressCard(child: _chart(context, weights)),
          const SizedBox(height: 12),
          button,
          const SizedBox(height: 24),
          Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final weight in weights.take(_latestCount))
                  WeightTile(weight, today: today),
              ],
            ),
          ),
          if (weights.length > _latestCount)
            TextButton(
              onPressed: () => context.go(AppRoutes.weights),
              child: const Text('Ver todos'),
            ),
        ],
        AsyncValue(hasValue: true) when !isLoading => [
          const EmptyState(
            title: 'Tu peso',
            message:
                'Anótalo una vez por semana y aquí verás si subes o bajas.',
          ),
          const SizedBox(height: 12),
          button,
        ],
        AsyncValue(hasError: true) => const [
          EmptyState(
            title: 'No se pudo abrir tu peso',
            message: 'Cierra la app y ábrela otra vez.',
          ),
        ],
        _ => const [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      },
    );
  }

  Widget _chart(BuildContext context, List<BodyWeight> weights) {
    final oldest = today.startOfWeek.plusDays(-51 * DateTime.daysPerWeek);
    final all = weeklyAverages(weights);
    final recent = [
      for (final week in all)
        if (!week.day.isBefore(oldest)) week,
    ];
    // After a long time without any, the last one is still worth showing.
    final weeks = recent.isEmpty ? [all.last] : recent;
    final BodyWeight(day: first, kg: firstKg) = weeks.first;
    final BodyWeight(day: last, kg: lastKg) = weeks.last;
    final span = first.daysUntil(last);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartPanel.line(
          values: [
            for (final BodyWeight(day: monday, :kg) in weeks)
              ChartValue(
                value: kg,
                mark: weightText(roundedAverage(kg)),
                title: averageText(kg),
                caption: 'Promedio · ${weekText(monday, today: today)}',
              ),
          ],
          positions: [
            for (final BodyWeight(day: monday) in weeks)
              span == 0 ? 0 : first.daysUntil(monday) / span,
          ],
          start: shortDay(first),
          end: last == today.startOfWeek ? 'Esta semana' : shortDay(last),
        ),
        const SizedBox(height: 16),
        Text(
          weeks.length == 1
              ? 'La próxima semana verás aquí si subes o bajas.'
              : changeText(
                  roundedAverage(lastKg) - roundedAverage(firstKg),
                  amountText: averageText,
                  since: first,
                  today: today,
                ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}
