import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/now_builder.dart';
import 'progress_providers.dart';
import 'weight_tile.dart';

/// Every weight that was written down, to correct them.
class WeightsScreen extends ConsumerWidget {
  const WeightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weights = ref.watch(bodyWeightsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Mi peso')),
      body: NowBuilder(
        builder: (context, now) => ListView.builder(
          padding: EdgeInsets.only(bottom: AppShell.endSpaceOf(context)),
          itemCount: weights.length,
          itemBuilder: (context, index) =>
              WeightTile(weights[index], today: now.dateOnly),
        ),
      ),
    );
  }
}
