import 'package:material_ui/material_ui.dart';

import '../domain/muscle.dart';

class MuscleFilter extends StatelessWidget {
  const MuscleFilter({
    super.key,
    required this.groups,
    required this.selected,
    required this.onSelected,
  });

  final Set<MuscleGroup> groups;

  /// Null shows every muscle.
  final MuscleGroup? selected;
  final ValueChanged<MuscleGroup?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        spacing: 8,
        children: [
          for (final group in [
            null,
            ...MuscleGroup.values.where(groups.contains),
          ])
            ChoiceChip(
              label: Text(group?.label ?? 'Todos'),
              selected: group == selected,
              onSelected: (_) => onSelected(group),
            ),
        ],
      ),
    );
  }
}
