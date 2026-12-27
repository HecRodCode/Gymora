import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/reminders/data/reminder_settings_store.dart';
import 'package:gymora/features/reminders/domain/reminder.dart';
import 'package:gymora/features/reminders/domain/reminder_settings.dart';

void main() {
  late Directory storage;
  setUp(() => storage = Directory.systemTemp.createTempSync('gymora'));
  tearDown(() => storage.deleteSync(recursive: true));

  test('keeps what was chosen', () {
    const settings = ReminderSettings(
      isOn: true,
      off: {ReminderKind.weight},
      gymMinute: 1080,
      weightWeekday: DateTime.sunday,
      weightMinute: 540,
      photosMinute: 430,
      weekMinute: 1200,
    );
    ReminderSettingsStore(storage).write(settings);
    expect(ReminderSettingsStore(storage).read().toJson(), settings.toJson());
  });

  test('starts again when the file is missing or damaged', () {
    final initial = const ReminderSettings().toJson();
    expect(ReminderSettingsStore(storage).read().toJson(), initial);
    File('${storage.path}/reminders.json').writeAsStringSync('{"isOn": tr');
    expect(ReminderSettingsStore(storage).read().toJson(), initial);
  });
}
