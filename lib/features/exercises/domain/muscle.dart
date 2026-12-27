/// Sections of the catalog filter.
enum MuscleGroup {
  chest('Pecho'),
  back('Espalda'),
  shoulders('Hombros'),
  biceps('Bíceps'),
  triceps('Tríceps'),
  quadriceps('Cuádriceps'),
  hamstrings('Femorales'),
  glutes('Glúteos'),
  calves('Pantorrillas'),
  abdominals('Abdomen'),
  forearms('Antebrazos'),
  neck('Cuello');

  const MuscleGroup(this.label);

  final String label;

  /// Asset path of a close-up. Those that no exercise works have none.
  String get picture => 'assets/exercises/muscles/$name.webp';
}

/// Muscles as the catalog names them in [key].
enum Muscle {
  chest('chest', 'Pecho', MuscleGroup.chest),
  lats('lats', 'Dorsales', MuscleGroup.back),
  middleBack('middle back', 'Espalda media', MuscleGroup.back),
  lowerBack('lower back', 'Espalda baja', MuscleGroup.back),
  traps('traps', 'Trapecios', MuscleGroup.back),
  shoulders('shoulders', 'Hombros', MuscleGroup.shoulders),
  biceps('biceps', 'Bíceps', MuscleGroup.biceps),
  triceps('triceps', 'Tríceps', MuscleGroup.triceps),
  forearms('forearms', 'Antebrazos', MuscleGroup.forearms),
  quadriceps('quadriceps', 'Cuádriceps', MuscleGroup.quadriceps),
  hamstrings('hamstrings', 'Femorales', MuscleGroup.hamstrings),
  glutes('glutes', 'Glúteos', MuscleGroup.glutes),
  abductors('abductors', 'Abductores', MuscleGroup.glutes),
  adductors('adductors', 'Aductores', MuscleGroup.glutes),
  calves('calves', 'Pantorrillas', MuscleGroup.calves),
  abdominals('abdominals', 'Abdomen', MuscleGroup.abdominals),
  neck('neck', 'Cuello', MuscleGroup.neck);

  const Muscle(this.key, this.label, this.group);

  final String key;
  final String label;
  final MuscleGroup group;

  static Muscle fromKey(String key) =>
      values.firstWhere((muscle) => muscle.key == key);
}
