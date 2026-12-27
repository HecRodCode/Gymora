import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/app.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/database/database_provider.dart';
import 'package:gymora/core/device.dart';
import 'package:gymora/core/files/photo_files_provider.dart';
import 'package:gymora/core/sync/sync_providers.dart';
import 'package:gymora/features/auth/presentation/auth_providers.dart';
import 'package:gymora/features/exercises/data/exercise_catalog_loader.dart';
import 'package:gymora/features/exercises/domain/exercise_catalog.dart';
import 'package:gymora/features/exercises/presentation/exercise_providers.dart';
import 'package:gymora/features/photos/data/photo_camera.dart';
import 'package:gymora/features/photos/presentation/photo_providers.dart';
import 'package:gymora/features/reminders/data/reminder_settings_store.dart';
import 'package:gymora/features/reminders/domain/reminder_settings.dart';
import 'package:gymora/features/reminders/presentation/reminder_providers.dart';
import 'package:material_ui/material_ui.dart' show NavigationBar, Tooltip;
import 'package:gymora/features/routines/data/routine_plan_loader.dart';
import 'package:gymora/features/routines/domain/routine_plan.dart';
import 'package:gymora/features/routines/presentation/routine_providers.dart';
import 'package:gymora/features/warm_up/data/warm_up_loader.dart';
import 'package:gymora/features/warm_up/domain/warm_up.dart';
import 'package:gymora/features/warm_up/presentation/warm_up_providers.dart';

import 'fake_auth_repository.dart';
import 'fake_device.dart';
import 'fake_phone_notifications.dart';
import 'fake_photo_camera.dart';
import 'fake_remote_files.dart';
import 'fake_remote_tables.dart';
import 'test_database.dart';

/// The catalog that ships with the app, read without the asset bundle.
final ExerciseCatalog testCatalog = parseExerciseCatalog([
  for (final file in exerciseCatalogFiles) File(file).readAsStringSync(),
]);

final List<RoutinePlan> testPlans = parseRoutinePlans(
  File(routinePlansFile).readAsStringSync(),
);

final WarmUp testWarmUp = parseWarmUp(File(warmUpFile).readAsStringSync());

/// Runs the whole app on a small phone screen. The user already said no to the
/// [reminders], unless others are given.
Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  AppDatabase? database,
  FakeRemoteTables? remote,
  Directory? storage,
  FakePhotoCamera? camera,
  FakeDevice? device,
  FakePhoneNotifications? notifications,
  ReminderSettings reminders = const ReminderSettings(isOn: false),
}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = database ?? createTestDatabase();
  if (database == null) addTearDown(data.close);
  final folder = storage ?? Directory.systemTemp.createTempSync('gymora');
  if (storage == null) {
    addTearDown(() => folder.deleteSync(recursive: true));
  }
  ReminderSettingsStore(folder).write(reminders);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        exerciseCatalogProvider.overrideWith((ref) => testCatalog),
        routinePlansProvider.overrideWith((ref) => testPlans),
        warmUpProvider.overrideWith((ref) => testWarmUp),
        databaseProvider.overrideWith(
          (ref) => ref.watch(currentUserProvider) == null ? null : data,
        ),
        remoteTablesProvider.overrideWithValue(remote ?? FakeRemoteTables()),
        remoteFilesProvider.overrideWithValue(FakeRemoteFiles()),
        storageProvider.overrideWithValue(folder),
        openCameraProvider.overrideWithValue(
          camera?.call ??
              ({required isFront}) => throw CameraFailure.unavailable,
        ),
        deviceProvider.overrideWithValue(device ?? FakeDevice()),
        phoneNotificationsProvider.overrideWithValue(
          notifications ?? FakePhoneNotifications(),
        ),
      ],
      child: const GymoraApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// The icon of a tab, by its name.
Finder tabNamed(String name) => find.descendant(
  of: find.byType(NavigationBar),
  matching: find.byWidgetPredicate(
    (widget) => widget is Tooltip && widget.message == name,
  ),
);
