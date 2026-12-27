import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../weight_text.dart';

/// A weight to type, with buttons to change it a bit.
class WeightField extends StatelessWidget {
  const WeightField({
    super.key,
    required this.controller,
    required this.step,
    required this.max,
    this.autofocus = false,
    required this.onChanged,
    required this.onSubmitted,
  });

  static final formatters = [
    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
    LengthLimitingTextInputFormatter(7),
  ];

  final TextEditingController controller;
  final double step;
  final double max;
  final bool autofocus;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  void _add(double difference) {
    final kg = (parseWeight(controller.text) ?? 0) + difference;
    controller.text = weightText(kg.clamp(0, max));
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.outlined(
        tooltip: 'Peso: menos',
        icon: const Icon(Icons.remove),
        onPressed: () => _add(-step),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: formatters,
          onChanged: (_) => onChanged(),
          onSubmitted: (_) => onSubmitted(),
          decoration: const InputDecoration(labelText: 'Peso en kg'),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.outlined(
        tooltip: 'Peso: más',
        icon: const Icon(Icons.add),
        onPressed: () => _add(step),
      ),
    ],
  );
}
