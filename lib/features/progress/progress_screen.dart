import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/widgets/now_builder.dart';
import '../../core/widgets/section_picker.dart';
import '../../core/widgets/tab_page.dart';
import 'presentation/training_section.dart';
import 'presentation/weight_section.dart';

/// How the body changes and how the training goes.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

enum _Section { body, training }

class _ProgressScreenState extends State<ProgressScreen> {
  var _section = _Section.body;

  @override
  Widget build(BuildContext context) => NowBuilder(
    builder: (context, now) => TabPage(
      title: 'Progreso',
      children: [
        SectionPicker(
          sections: const {
            _Section.body: 'Mi cuerpo',
            _Section.training: 'Mis entrenos',
          },
          selected: _section,
          onChanged: (section) => setState(() => _section = section),
        ),
        switch (_section) {
          _Section.body => WeightSection(today: now.dateOnly),
          _Section.training => TrainingSection(today: now.dateOnly),
        },
      ],
    ),
  );
}
