import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/widgets/now_builder.dart';
import '../../core/widgets/section_picker.dart';
import '../../core/widgets/tab_page.dart';
import '../photos/presentation/photos_section.dart';
import 'presentation/training_section.dart';
import 'presentation/weight_section.dart';

/// How the body changes and how the training goes.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

enum _Section { weight, photos, training }

class _ProgressScreenState extends State<ProgressScreen> {
  var _section = _Section.weight;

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
