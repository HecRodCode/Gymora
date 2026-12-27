import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/body_weight.dart';
import 'progress_text.dart';
import 'weight_sheet.dart';

/// A weight that can be corrected.
class WeightTile extends ConsumerWidget {
  const WeightTile(this.weight, {super.key, required this.today});

  final BodyWeight weight;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(
        kilosText(weight.kg),
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        pastDayText(weight.day, today: today),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => recordWeight(context, ref, day: weight.day),
    );
  }
}
