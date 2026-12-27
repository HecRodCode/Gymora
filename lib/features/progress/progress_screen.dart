import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/router/app_routes.dart';
import '../../core/widgets/now_builder.dart';
import '../../core/widgets/section_picker.dart';
import '../../core/widgets/tab_page.dart';
import '../photos/presentation/photos_section.dart';
import 'presentation/progress_providers.dart';
import 'presentation/training_section.dart';
import 'presentation/weight_section.dart';
import 'presentation/weight_sheet.dart';

/// How the body changes and how the training goes.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, this.asksForWeight = false});

  /// Asks for a new weight over this screen.
  final bool asksForWeight;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

enum _Section { weight, photos, training }

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  var _section = _Section.weight;

  @override
  void initState() {
    super.initState();
    if (widget.asksForWeight) _askForWeight();
  }

  @override
  void didUpdateWidget(ProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.asksForWeight && !oldWidget.asksForWeight) {
      _section = _Section.weight;
      _askForWeight();
    }
  }

  Future<void> _askForWeight() async {
    // It suggests the last one. This also waits for the screen to be built.
    await ref.read(bodyWeightsProvider.future);
    if (!mounted) return;
    // Only once, not every time that this tab opens.
    context.go(AppRoutes.progress);
    await recordWeight(context, ref);
  }

  @override
  Widget build(BuildContext context) => NowBuilder(
    builder: (context, now) => TabPage(
      title: 'Progreso',
      children: [
        SectionPicker(
          sections: const {
            _Section.weight: 'Peso',
            _Section.photos: 'Fotos',
            _Section.training: 'Entrenos',
          },
          selected: _section,
          onChanged: (section) => setState(() => _section = section),
        ),
        switch (_section) {
          _Section.weight => WeightSection(today: now.dateOnly),
          _Section.photos => PhotosSection(today: now.dateOnly),
          _Section.training => TrainingSection(today: now.dateOnly),
        },
      ],
    ),
  );
}
