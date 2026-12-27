import 'dart:io';

import '../../../core/files/json_file.dart';
import '../domain/reminder_settings.dart';

/// Keeps the settings in a small file.
class ReminderSettingsStore {
  ReminderSettingsStore(Directory storage)
    : _file = JsonFile(storage, 'reminders.json');

  final JsonFile _file;

  ReminderSettings read() =>
      _file.read(ReminderSettings.fromJson) ?? const ReminderSettings();

  void write(ReminderSettings settings) => _file.write(settings.toJson());
}
