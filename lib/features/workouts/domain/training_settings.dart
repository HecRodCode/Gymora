import 'package:flutter/foundation.dart';

import '../../exercises/domain/equipment.dart';

/// Equipment whose weights change in the same way.
enum WeightKind {
  bar({Equipment.barbell, Equipment.ezBar}),
  dumbbell({Equipment.dumbbell, Equipment.kettlebells}),
  machine({Equipment.machine, Equipment.cable});

  const WeightKind(this.equipment);

  final Set<Equipment> equipment;
}

/// How the user trains and what their gym has.
@immutable
class TrainingSettings {
  const TrainingSettings({
    this.steps = const {},
    this.timesToIncrease = 2,
    this.showsWarmUp = true,
  });

  factory TrainingSettings.fromJson(Map<String, Object?> json) {
    const initial = TrainingSettings();
    final steps = json['steps'] as Map<String, Object?>? ?? const {};
    return TrainingSettings(
      steps: {
        for (final kind in WeightKind.values)
          if (steps[kind.name] case final num kg when kg > 0)
            kind: kg.toDouble(),
      },
      timesToIncrease:
          json['timesToIncrease'] as int? ?? initial.timesToIncrease,
      showsWarmUp: json['showsWarmUp'] as bool? ?? initial.showsWarmUp,
    );
  }

  /// [timesToIncrease] when more weight is never offered.
  static const never = 0;

  /// Kilos from one weight to the next. The usual ones for those that are not
  /// here.
  final Map<WeightKind, double> steps;

  /// How many workouts in a row reach the goal before offering more weight.
  final int timesToIncrease;
  final bool showsWarmUp;

  double? stepOf(Equipment? equipment) => steps.entries
      .where((entry) => entry.key.equipment.contains(equipment))
      .firstOrNull
      ?.value;

  TrainingSettings withStep(WeightKind kind, double? kg) => copyWith(
    steps: {
      for (final MapEntry(:key, :value) in steps.entries)
        if (key != kind) key: value,
      kind: ?kg,
    },
  );

  TrainingSettings copyWith({
    Map<WeightKind, double>? steps,
    int? timesToIncrease,
    bool? showsWarmUp,
  }) => TrainingSettings(
    steps: steps ?? this.steps,
    timesToIncrease: timesToIncrease ?? this.timesToIncrease,
    showsWarmUp: showsWarmUp ?? this.showsWarmUp,
  );

  Map<String, Object?> toJson() => {
    'steps': {
      // Always in the same order, to compare them.
      for (final kind in WeightKind.values) kind.name: ?steps[kind],
    },
    'timesToIncrease': timesToIncrease,
    'showsWarmUp': showsWarmUp,
  };
}
