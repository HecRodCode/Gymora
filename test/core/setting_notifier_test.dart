import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/files/photo_files.dart';
import 'package:gymora/core/files/photo_files_provider.dart';
import 'package:gymora/core/settings/settings_repository.dart';
import 'package:gymora/core/sync/photo_sync.dart';
import 'package:gymora/core/sync/sync_service.dart';
import 'package:gymora/core/theme/theme_mode_provider.dart';
import 'package:gymora/features/reminders/domain/reminder_settings.dart';
import 'package:gymora/features/reminders/presentation/reminder_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_remote_files.dart';
import '../support/fake_remote_tables.dart';
import '../support/test_database.dart';

/// A phone with its own files and database.
class _Phone {
  _Phone(this._remote) {
    addTearDown(() async {
      await database.close();
      storage.deleteSync(recursive: true);
    });
  }

  final FakeRemoteTables _remote;
  final AppDatabase database = createTestDatabase();
  final Directory storage = Directory.systemTemp.createTempSync('gymora');

  /// Opens the app. Nobody is signed in when it is without an account.
  ProviderContainer open({bool hasAccount = true}) {
    final container = ProviderContainer(
      overrides: [
        storageProvider.overrideWithValue(storage),
        settingsRepositoryProvider.overrideWithValue(
          hasAccount ? SettingsRepository(database, userId: 'user-1') : null,
        ),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(themeModeProvider, (_, _) {})
      ..listen(reminderSettingsProvider, (_, _) {});
    return container;
  }

  Future<void> sync() async {
    await pumpEventQueue();
    await SyncService(
      database,
      _remote,
      PhotoSync(PhotoFiles(storage, userId: 'user-1'), FakeRemoteFiles()),
    ).run();
    await pumpEventQueue();
  }
}

void main() {
  late FakeRemoteTables remote;
  setUp(() => remote = FakeRemoteTables());

  test('are remembered after closing the app, without an account', () {
    final phone = _Phone(remote);
    expect(
      phone.open(hasAccount: false).read(themeModeProvider),
      ThemeMode.system,
    );
    phone
        .open(hasAccount: false)
        .read(themeModeProvider.notifier)
        .save(ThemeMode.dark);
    expect(
      phone.open(hasAccount: false).read(themeModeProvider),
      ThemeMode.dark,
    );

    // Damaged, or saved by a version of the app that had something else.
    for (final content in ['{"mode":"sepia"}', '{"mode": "da']) {
      File('${phone.storage.path}/theme.json').writeAsStringSync(content);
      expect(
        phone.open(hasAccount: false).read(themeModeProvider),
        ThemeMode.system,
      );
    }
  });

  test('come back on another phone', () async {
    final old = _Phone(remote);
    final app = old.open();
    app.read(themeModeProvider.notifier).save(ThemeMode.dark);
    app
        .read(reminderSettingsProvider.notifier)
        .save(const ReminderSettings(isOn: true, gymMinute: 18 * 60));
    await old.sync();

    final phone = _Phone(remote);
    final newApp = phone.open();
    expect(newApp.read(themeModeProvider), ThemeMode.system);
    await phone.sync();
    expect(newApp.read(themeModeProvider), ThemeMode.dark);
    // It needs the permission of the new phone, so it asks again.
    expect(newApp.read(reminderSettingsProvider).isOn, isNull);
    expect(newApp.read(reminderSettingsProvider).gymMinute, 18 * 60);
    // Ready for the next time, even before the database opens.
    expect(
      phone.open(hasAccount: false).read(themeModeProvider),
      ThemeMode.dark,
    );
  });

  test('answering on a new phone keeps the times of the account', () async {
    final old = _Phone(remote);
    old
        .open()
        .read(reminderSettingsProvider.notifier)
        .save(const ReminderSettings(isOn: true, gymMinute: 18 * 60));
    await old.sync();

    final phone = _Phone(remote);
    final app = phone.open();
    app
        .read(reminderSettingsProvider.notifier)
        .save(const ReminderSettings(isOn: true));
    await phone.sync();

    final settings = app.read(reminderSettingsProvider);
    expect(settings.isOn, isTrue);
    expect(settings.gymMinute, 18 * 60);
  });

  test('what was chosen before the account kept it is uploaded', () async {
    final phone = _Phone(remote);
    phone
        .open(hasAccount: false)
        .read(themeModeProvider.notifier)
        .save(ThemeMode.light);
    expect(remote.rows('settings'), isEmpty);

    phone.open();
    await phone.sync();
    final row = remote.rows('settings').values.single;
    expect(row['name'], 'theme');
    expect(row['value'], '{"mode":"light"}');
  });

  test('several changes in a row end in the last one', () async {
    final phone = _Phone(remote);
    final app = phone.open();
    final seen = <ThemeMode>[];
    app.listen(themeModeProvider, (_, mode) => seen.add(mode));
    const modes = [ThemeMode.dark, ThemeMode.light, ThemeMode.dark];
    for (final mode in modes) {
      app.read(themeModeProvider.notifier).save(mode);
    }
    await phone.sync();

    expect(seen, modes);
    expect(remote.rows('settings').values.single['value'], '{"mode":"dark"}');
  });

  test('ignores what another version of the app wrote', () async {
    final phone = _Phone(remote);
    final app = phone.open();
    app.read(themeModeProvider.notifier).save(ThemeMode.dark);
    await phone.sync();
    await SettingsRepository(
      phone.database,
      userId: 'user-1',
    ).save('theme', {'mode': 'sepia'});
    await pumpEventQueue();

    expect(app.read(themeModeProvider), ThemeMode.dark);
  });
}
