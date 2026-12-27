import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/setting_notifier.dart';
import '../domain/training_settings.dart';

final trainingSettingsProvider =
    NotifierProvider<TrainingSettingsNotifier, TrainingSettings>(
      TrainingSettingsNotifier.new,
    );

class TrainingSettingsNotifier extends SettingNotifier<TrainingSettings> {
  @override
  String get name => 'training';

  @override
  TrainingSettings get initial => const TrainingSettings();

  @override
  Map<String, Object?> encode(TrainingSettings value) => value.toJson();

  @override
  TrainingSettings decode(Map<String, Object?> json) =>
      TrainingSettings.fromJson(json);
}
