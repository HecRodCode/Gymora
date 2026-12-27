import 'package:material_ui/material_ui.dart';

/// Switches between the parts of a tab, so that none is far down.
class SectionPicker<T> extends StatelessWidget {
  const SectionPicker({
    super.key,
    required this.sections,
    required this.selected,
    required this.onChanged,
  });

  /// The name of each one.
  final Map<T, String> sections;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        segments: [
          for (final MapEntry(key: section, value: name) in sections.entries)
            ButtonSegment(value: section, label: Text(name)),
        ],
        selected: {selected},
        onSelectionChanged: (selection) => onChanged(selection.single),
      ),
    ),
  );
}
