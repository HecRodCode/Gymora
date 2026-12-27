import 'dart:convert';
import 'dart:io';

import '../domain/reminder_settings.dart';

/// Keeps the settings in a small file. They belong to the phone, so they are
/// not uploaded.
class ReminderSettingsStore {
  ReminderSettingsStore(Directory storage)
    : _file = File('${storage.path}/reminders.json');

  final File _file;

  ReminderSettings read() {
    if (!_file.existsSync()) return const ReminderSettings();
    try {
      return ReminderSettings.fromJson(
        jsonDecode(_file.readAsStringSync()) as Map<String, Object?>,
      );
    } on Object {
      // Damaged, for example without space on the phone.
      return const ReminderSettings();
    }
  }

  void write(ReminderSettings settings) =>
      _file.writeAsStringSync(jsonEncode(settings), flush: true);
}
