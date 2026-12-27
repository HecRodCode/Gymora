import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A number with buttons to change it.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.label,
    required this.value,
    this.step = 1,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int step;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          IconButton.outlined(
            tooltip: '$label: menos',
            icon: const Icon(Icons.remove),
            onPressed: value > step
                ? () => onChanged(math.max(value - step, step))
                : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: text.headlineSmall,
            ),
          ),
          IconButton.outlined(
            tooltip: '$label: más',
            icon: const Icon(Icons.add),
            onPressed: value < max
                ? () => onChanged(math.min(value + step, max))
                : null,
          ),
        ],
      ),
    );
  }
}
