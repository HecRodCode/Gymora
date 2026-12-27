import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/weight_text.dart';
import '../../../core/widgets/settings_group.dart';
import '../domain/training_settings.dart';
import 'training_settings_provider.dart';

/// How the user trains and what their gym has.
class TrainingSettingsScreen extends ConsumerWidget {
  const TrainingSettingsScreen({super.key});

  static const _steps = [1.0, 2.0, 2.5, 5.0, 10.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(trainingSettingsProvider);
    final save = ref.read(trainingSettingsProvider.notifier).save;

    return Scaffold(
      appBar: AppBar(title: const Text('Entrenamiento')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SettingsGroup(
            title: 'Cuánto cambia el peso',
            description: 'Con cada toque de − y +, según lo que hay en tu gym.',
            children: [
              for (final kind in WeightKind.values)
                ChoiceTile<double?>(
                  title: _nameOf(kind),
                  selected: settings.steps[kind],
                  options: [
                    Choice(null, 'Automático', _usualOf(kind)),
                    for (final kg in _steps) Choice(kg, '${weightText(kg)} kg'),
                  ],
                  onChanged: (kg) => save(settings.withStep(kind, kg)),
                ),
            ],
          ),
          SettingsGroup(
            title: 'Subir de peso',
            description:
                'El botón de más peso se pone amarillo cuando completas un '
                'ejercicio varias veces seguidas.',
            children: [
              ChoiceTile(
                title: 'Avisarme',
                selected: settings.timesToIncrease,
                options: const [
                  Choice(1, 'Tras 1 vez'),
                  Choice(2, 'Tras 2 veces'),
                  Choice(3, 'Tras 3 veces'),
                  Choice(TrainingSettings.never, 'Nunca'),
                ],
                onChanged: (times) =>
                    save(settings.copyWith(timesToIncrease: times)),
              ),
            ],
          ),
          SettingsGroup(
            title: 'Calentamiento',
            children: [
              SwitchListTile(
                title: const Text('Mostrarlo antes de entrenar'),
                value: settings.showsWarmUp,
                onChanged: (isOn) => save(settings.copyWith(showsWarmUp: isOn)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _nameOf(WeightKind kind) => switch (kind) {
    WeightKind.bar => 'Barra',
    WeightKind.dumbbell => 'Mancuernas',
    WeightKind.machine => 'Máquinas y poleas',
  };

  /// What `weight_steps.dart` does.
  String _usualOf(WeightKind kind) => switch (kind) {
    WeightKind.bar => '2,5 kg',
    WeightKind.dumbbell => '1 kg hasta los 10 kg. Después, 2 o 2,5 kg.',
    WeightKind.machine => '2,5 kg hasta los 20 kg. Después, 5 kg.',
  };
}
