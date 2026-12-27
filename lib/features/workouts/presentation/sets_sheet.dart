import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/number_stepper.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/workout.dart';
import '../domain/workout_item.dart';
import 'workout_text.dart';

/// Asks what was done in an exercise: the same in every set, unless the user
/// wants to write down each one.
class SetsSheet extends StatefulWidget {
  const SetsSheet._({
    required this.title,
    required this.exercise,
    required this.item,
    required this.initial,
    required this.lastTime,
    required this.isDone,
    required this.onShowGuide,
  });

  final String title;

  /// Null when it is not in the catalog of this version of the app.
  final Exercise? exercise;
  final WorkoutItem item;

  /// Null when the weight is unknown.
  final List<WorkoutSet>? initial;
  final List<WorkoutSet> lastTime;

  /// Whether it can be removed from the workout.
  final bool isDone;
  final VoidCallback onShowGuide;

  /// Returns null when it is closed without saving, and no sets to remove the
  /// exercise from the workout.
  static Future<List<WorkoutSet>?> open(
    BuildContext context, {
    required String title,
    required Exercise? exercise,
    required WorkoutItem item,
    required List<WorkoutSet>? initial,
    required List<WorkoutSet> lastTime,
    required bool isDone,
    required VoidCallback onShowGuide,
  }) => showModalBottomSheet<List<WorkoutSet>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SetsSheet._(
      title: title,
      exercise: exercise,
      item: item,
      initial: initial,
      lastTime: lastTime,
      isDone: isDone,
      onShowGuide: onShowGuide,
    ),
  );

  @override
  State<SetsSheet> createState() => _SetsSheetState();
}

class _SetsSheetState extends State<SetsSheet> {
  static const _weightStep = 2.5;
  static const _maxSets = 20;

  late final _weight = TextEditingController(
    text: switch (widget.initial) {
      [final first, ...] => weightText(first.weightKg),
      _ => '',
    },
  );
  late int _reps = widget.initial?.firstOrNull?.reps ?? widget.item.targetReps;
  late int _count = widget.initial?.length ?? widget.item.targetSets;

  /// One for each set, or none while they are all the same.
  final _rows = <_SetFields>[];
  String? _error;

  bool get _tracksTime => widget.exercise?.tracksTime ?? false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? const [];
    final isUniform = initial.every(
      (set) =>
          set.weightKg == initial.first.weightKg &&
          set.reps == initial.first.reps,
    );
    if (isUniform) return;
    for (final set in initial) {
      _rows.add(_SetFields(weightText(set.weightKg), '${set.reps}'));
    }
  }

  @override
  void dispose() {
    _weight.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _changeWeight(double difference) => setState(() {
    final kg = (parseWeight(_weight.text) ?? 0) + difference;
    _weight.text = weightText(kg.clamp(0, WorkoutSet.maxWeightKg));
    _error = null;
  });

  void _changeCount(int count) => setState(() {
    _count = count;
    if (_rows.isEmpty) return;
    while (_rows.length > count) {
      _rows.removeLast().dispose();
    }
    while (_rows.length < count) {
      _rows.add(_SetFields(_rows.last.weight.text, _rows.last.reps.text));
    }
  });

  void _separateSets() => setState(() {
    for (var i = 0; i < _count; i++) {
      _rows.add(_SetFields(_weight.text, '$_reps'));
    }
    _error = null;
  });

  void _save() {
    final sets = <WorkoutSet>[];
    for (var i = 0; i < _count; i++) {
      final kg = parseWeight(
        _rows.isEmpty ? _weight.text : _rows[i].weight.text,
      );
      final reps = _rows.isEmpty ? _reps : int.tryParse(_rows[i].reps.text);
      final error = switch ((kg, reps)) {
        (null, _) => 'Anota el peso',
        (final kg?, _) when kg > WorkoutSet.maxWeightKg =>
          'El máximo es ${weightText(WorkoutSet.maxWeightKg)} kg',
        (_, null) => 'Anota las repeticiones',
        (_, final reps?) when reps > WorkoutSet.maxReps =>
          'El máximo es ${WorkoutSet.maxReps}',
        _ => null,
      };
      if (error != null) {
        setState(
          () => _error = _rows.isEmpty
              ? '$error.'
              : '$error de la serie ${i + 1}.',
        );
        return;
      }
      sets.add(
        WorkoutSet(
          exerciseId: widget.item.exerciseId,
          number: i + 1,
          reps: reps!,
          weightKg: kg!,
        ),
      );
    }
    Navigator.of(context).pop(sets);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bottom = math.max(
      MediaQuery.viewInsetsOf(context).bottom,
      MediaQuery.paddingOf(context).bottom,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: theme.textTheme.headlineSmall),
          if (widget.lastTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Última vez: ${setsText(widget.lastTime, widget.exercise)}',
              style: muted,
            ),
          ],
          const SizedBox(height: 16),
          if (_rows.isEmpty) ...[
            _weightField(theme),
            const SizedBox(height: 8),
          ],
          Text(
            _error ?? weightHint(widget.exercise?.equipment),
            textAlign: TextAlign.center,
            style: _error == null
                ? muted
                : muted?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
          NumberStepper(
            label: 'Series',
            value: _count,
            max: _maxSets,
            onChanged: _changeCount,
          ),
          if (_rows.isEmpty) ...[
            NumberStepper(
              label: [
                _tracksTime ? 'Segundos' : 'Repeticiones',
                if (widget.exercise?.perSide ?? false) 'por lado',
              ].join(' '),
              value: _reps,
              step: _tracksTime ? 5 : 1,
              max: WorkoutSet.maxReps,
              onChanged: (reps) => setState(() => _reps = reps),
            ),
            if (_count > 1)
              TextButton(
                onPressed: _separateSets,
                child: const Text('Las series fueron distintas'),
              ),
          ] else
            for (final (index, row) in _rows.indexed) _setRow(index, row),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text('Guardar')),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              if (widget.exercise != null)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onShowGuide();
                  },
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Cómo se hace'),
                ),
              if (widget.isDone)
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(const <WorkoutSet>[]),
                  child: const Text('No lo hice'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weightField(ThemeData theme) => Row(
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
          autofocus: widget.initial == null,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: _SetFields.weightFormatters,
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
  );

  Widget _setRow(int index, _SetFields row) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 24),
          child: Text(
            '${index + 1}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: row.weight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            inputFormatters: _SetFields.weightFormatters,
            onChanged: (_) => setState(() => _error = null),
            decoration: const InputDecoration(labelText: 'kg'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: row.reps,
            keyboardType: TextInputType.number,
            textInputAction: index + 1 < _rows.length
                ? TextInputAction.next
                : TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              labelText: _tracksTime ? 'segundos' : 'reps',
            ),
          ),
        ),
      ],
    ),
  );
}

class _SetFields {
  _SetFields(String weight, String reps)
    : weight = TextEditingController(text: weight),
      reps = TextEditingController(text: reps);

  static final weightFormatters = [
    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
    LengthLimitingTextInputFormatter(7),
  ];

  final TextEditingController weight;
  final TextEditingController reps;

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}
