import 'package:intl/intl.dart';

import '../../exercises/domain/equipment.dart';
import '../../exercises/domain/exercise.dart';
import '../../routines/presentation/routine_text.dart';
import '../domain/workout.dart';

final _weight = NumberFormat('0.##', 'es');

/// Such as "42,5".
String weightText(double kg) => _weight.format(kg);

/// Accepts a comma or a point. Null when it is not a number.
double? parseWeight(String text) {
  final kg = double.tryParse(text.trim().replaceAll(',', '.'));
  // The server keeps two decimals.
  return kg == null ? null : (kg * 100).roundToDouble() / 100;
}

/// Such as "40 kg · 4 series de 8", or each set when they are different.
String setsText(List<WorkoutSet> sets, Exercise? exercise) {
  final WorkoutSet(:weightKg, :reps) = sets.first;
  if (sets.any((set) => set.weightKg != weightKg || set.reps != reps)) {
    return _eachSetText(sets, exercise);
  }
  return [
    if (weightKg > 0) '${weightText(weightKg)} kg',
    goalText(sets: sets.length, reps: reps, exercise: exercise),
  ].join(' · ');
}

/// Such as "40 kg × 8, 8, 7 · 45 kg × 6".
String _eachSetText(List<WorkoutSet> sets, Exercise? exercise) {
  final parts = <String>[];
  for (var i = 0; i < sets.length; i++) {
    final isSameWeight = i > 0 && sets[i].weightKg == sets[i - 1].weightKg;
    if (isSameWeight) {
      parts.last += ', ${sets[i].reps}';
    } else {
      final weightKg = sets[i].weightKg;
      parts.add(
        weightKg == 0
            ? '${sets[i].reps}'
            : '${weightText(weightKg)} kg × ${sets[i].reps}',
      );
    }
  }
  final unit = exercise?.tracksTime ?? false ? ' segundos' : '';
  return '${parts.join(' · ')}$unit';
}

/// Which weight to write down, since every equipment shows it differently.
String weightHint(Equipment? equipment) => switch (equipment) {
  Equipment.dumbbell => 'El de cada mancuerna.',
  Equipment.barbell || Equipment.ezBar => 'La barra y los discos juntos.',
  Equipment.machine || Equipment.cable => 'El que marca la máquina.',
  Equipment.bodyOnly => 'Déjalo en 0 si no usas peso extra.',
  _ => 'Pon 0 si no usaste peso.',
};

/// Such as "1 h 5 min". Null when it is so short that everything was recorded at
/// once.
String? durationText(Duration duration) {
  if (duration.inMinutes < 10) return null;
  final minutes = duration.inMinutes % 60;
  return [
    if (duration.inHours > 0) '${duration.inHours} h',
    if (minutes > 0 || duration.inHours == 0) '$minutes min',
  ].join(' ');
}
