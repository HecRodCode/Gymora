import 'package:material_ui/material_ui.dart';

import '../../../core/weight_text.dart';
import '../../../core/widgets/weight_field.dart';
import '../domain/workout.dart';

/// Writes down a weight, for when it is far from the one on the screen.
class WeightDialog extends StatefulWidget {
  const WeightDialog._({
    required this.title,
    required this.hint,
    required this.initial,
  });

  final String title;

  /// Which weight it is.
  final String hint;
  final double? initial;

  /// Null when it is closed without saving.
  static Future<double?> open(
    BuildContext context, {
    required String title,
    required String hint,
    required double? initial,
  }) => showDialog<double>(
    context: context,
    builder: (context) =>
        WeightDialog._(title: title, hint: hint, initial: initial),
  );

  @override
  State<WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<WeightDialog> {
  late final _weight = TextEditingController(
    text: switch (widget.initial) {
      final kg? => weightText(kg),
      null => '',
    },
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    // So that typing replaces it.
    _weight.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _weight.text.length,
    );
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _save() {
    final kg = parseWeight(_weight.text);
    if (kg != null && kg <= WorkoutSet.maxWeightKg) {
      Navigator.of(context).pop(kg);
      return;
    }
    setState(
      () => _error = kg == null
          ? 'Anota el peso.'
          : 'El máximo es ${weightText(WorkoutSet.maxWeightKg)} kg.',
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _weight,
      autofocus: true,
      style: Theme.of(context).textTheme.headlineSmall,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: WeightField.formatters,
      onChanged: (_) => setState(() => _error = null),
      onSubmitted: (_) => _save(),
      decoration: InputDecoration(
        labelText: 'Peso en kg',
        helperText: widget.hint,
        helperMaxLines: 3,
        errorText: _error,
        errorMaxLines: 3,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar'),
      ),
      TextButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );
}
