import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/weight_text.dart';
import '../../../core/widgets/weight_field.dart';
import '../domain/body_weight.dart';
import 'progress_providers.dart';
import 'progress_text.dart';

/// Asks for a weight and saves it. Give a [day] to correct the one it has.
Future<void> recordWeight(
  BuildContext context,
  WidgetRef ref, {
  DateTime? day,
}) async {
  final repository = ref.read(bodyWeightRepositoryProvider);
  final weights = ref.read(bodyWeightsProvider).value ?? const [];
  final change = await showModalBottomSheet<({DateTime day, double? kg})>(
    context: context,
    // Over the navigation bar.
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _WeightSheet(weights: weights, day: day),
  );
  switch (change) {
    case (:final day, kg: final kg?):
      await repository?.save(BodyWeight(day: day, kg: kg));
    case (:final day, kg: null):
      await repository?.delete(day);
    case null:
  }
}

class _WeightSheet extends StatefulWidget {
  const _WeightSheet({required this.weights, required this.day});

  /// Newest first.
  final List<BodyWeight> weights;

  /// Null to write down a new one.
  final DateTime? day;

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  static const _step = 0.1;

  final _today = DateTime.now().dateOnly;
  late DateTime _day = widget.day ?? _today;
  late final _weight = TextEditingController(text: _suggestion);
  String? _error;

  BodyWeight? get _saved =>
      widget.weights.where((weight) => weight.day == _day).firstOrNull;

  /// It changes little from one time to the next.
  String get _suggestion => switch (_saved ?? widget.weights.firstOrNull) {
    BodyWeight(:final kg) => weightText(kg),
    null => '',
  };

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _chooseDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(_today.year - 5),
      lastDate: _today,
      helpText: '¿Cuándo te pesaste?',
      confirmText: 'Aceptar',
    );
    if (day == null || !mounted) return;
    setState(() {
      _day = day.dateOnly;
      _weight.text = _suggestion;
      _error = null;
    });
  }

  void _save() {
    final kg = parseWeight(_weight.text);
    if (kg == null || kg < BodyWeight.minKg || kg > BodyWeight.maxKg) {
      setState(
        () => _error =
            'Escribe un peso entre ${weightText(BodyWeight.minKg)} y '
            '${weightText(BodyWeight.maxKg)} kg.',
      );
      return;
    }
    Navigator.of(context).pop((day: _day, kg: kg));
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
    final dayText = pastDayText(_day, today: _today);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.day == null ? 'Anotar peso' : 'Cambiar peso',
            style: theme.textTheme.headlineSmall,
          ),
          if (widget.day == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: _chooseDay,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(dayText),
              ),
            )
          else ...[
            const SizedBox(height: 4),
            Text(dayText, style: muted),
          ],
          const SizedBox(height: 16),
          WeightField(
            controller: _weight,
            more: (kg) => kg + _step,
            less: (kg) => kg - _step,
            max: BodyWeight.maxKg,
            autofocus: widget.weights.isEmpty,
            onChanged: () => setState(() => _error = null),
            onSubmitted: _save,
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Mejor en ayunas y con la misma báscula.',
            textAlign: TextAlign.center,
            style: _error == null
                ? muted
                : muted?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Guardar')),
          if (_saved != null)
            TextButton(
              onPressed: () => Navigator.of(context).pop((day: _day, kg: null)),
              child: const Text('Borrar este peso'),
            ),
        ],
      ),
    );
  }
}
