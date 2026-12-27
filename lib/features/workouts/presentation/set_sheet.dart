import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/number_stepper.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/workout.dart';
import 'workout_text.dart';

typedef SetResult = ({double weightKg, int reps});

/// Asks for the weight and the repetitions of a set.
class SetSheet extends StatefulWidget {
  const SetSheet._({
    required this.title,
    required this.exercise,
    required this.weightKg,
    required this.reps,
  });

  final String title;

  /// Null when it is not in the catalog of this version of the app.
  final Exercise? exercise;
  final double? weightKg;
  final int reps;

  /// Returns null when it is closed without saving.
  static Future<SetResult?> open(
    BuildContext context, {
    required String title,
    required Exercise? exercise,
    required double? weightKg,
    required int reps,
  }) => showModalBottomSheet<SetResult>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SetSheet._(
      title: title,
      exercise: exercise,
      weightKg: weightKg,
      reps: reps,
    ),
  );

  @override
  State<SetSheet> createState() => _SetSheetState();
}

class _SetSheetState extends State<SetSheet> {
  static const _weightStep = 2.5;

  late final _weight = TextEditingController(
    text: switch (widget.weightKg) {
      final kg? => weightText(kg),
      null => '',
    },
  );
  late int _reps = widget.reps;
  String? _error;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _changeWeight(double difference) => setState(() {
    final kg = (parseWeight(_weight.text) ?? 0) + difference;
    _weight.text = weightText(kg.clamp(0, WorkoutSet.maxWeightKg));
    _error = null;
  });

  void _save() {
    final kg = parseWeight(_weight.text);
    if (kg == null || kg > WorkoutSet.maxWeightKg) {
      setState(
        () => _error = kg == null
            ? 'Anota el peso.'
            : 'El máximo es ${weightText(WorkoutSet.maxWeightKg)} kg.',
      );
      return;
    }
    Navigator.of(context).pop((weightKg: kg, reps: _reps));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tracksTime = widget.exercise?.tracksTime ?? false;
    final bottom = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.paddingOf(context).bottom,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.outlined(
                tooltip: 'Peso: menos',
                icon: const Icon(Icons.remove),
                onPressed: () => _changeWeight(-_weightStep),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _weight,
                  autofocus: widget.weightKg == null,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    LengthLimitingTextInputFormatter(7),
                  ],
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _save(),
                  decoration: const InputDecoration(labelText: 'Peso en kg'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Peso: más',
                icon: const Icon(Icons.add),
                onPressed: () => _changeWeight(_weightStep),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? weightHint(widget.exercise?.equipment),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: _error == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 16),
          NumberStepper(
            label: [
              tracksTime ? 'Segundos' : 'Repeticiones',
              if (widget.exercise?.perSide ?? false) 'por lado',
            ].join(' '),
            value: _reps,
            step: tracksTime ? 5 : 1,
            max: WorkoutSet.maxReps,
            onChanged: (reps) => setState(() => _reps = reps),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Guardar serie')),
        ],
      ),
    );
  }
}
