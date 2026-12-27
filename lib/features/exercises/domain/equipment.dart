/// Equipment as the catalog names it in [key].
enum Equipment {
  barbell('barbell', 'Barra'),
  dumbbell('dumbbell', 'Mancuernas'),
  machine('machine', 'Máquina'),
  cable('cable', 'Polea'),
  bodyOnly('body only', 'Peso corporal'),
  ezBar('e-z curl bar', 'Barra Z'),
  kettlebells('kettlebells', 'Pesa rusa'),
  bands('bands', 'Bandas'),
  exerciseBall('exercise ball', 'Pelota de ejercicio'),
  medicineBall('medicine ball', 'Balón medicinal'),
  foamRoll('foam roll', 'Rodillo de espuma'),
  other('other', 'Otro equipo');

  const Equipment(this.key, this.label);

  final String key;
  final String label;

  static Equipment fromKey(String? key) => values.firstWhere(
    (equipment) => equipment.key == key,
    orElse: () => other,
  );
}
