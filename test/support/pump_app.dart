import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/app.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/database/database_provider.dart';
import 'package:gymora/core/sync/sync_providers.dart';
import 'package:gymora/features/auth/presentation/auth_providers.dart';
import 'package:gymora/features/exercises/data/exercise_catalog_loader.dart';
import 'package:gymora/features/exercises/domain/exercise_catalog.dart';
import 'package:gymora/features/exercises/presentation/exercise_providers.dart';
import 'package:gymora/features/routines/data/routine_plan_loader.dart';
import 'package:gymora/features/routines/domain/routine_plan.dart';
import 'package:gymora/features/routines/presentation/routine_providers.dart';

import 'fake_auth_repository.dart';
import 'fake_remote_tables.dart';
import 'test_database.dart';

/// The catalog that ships with the app, read without the asset bundle.
final ExerciseCatalog testCatalog = parseExerciseCatalog([
  for (final file in exerciseCatalogFiles) File(file).readAsStringSync(),
]);

final List<RoutinePlan> testPlans = parseRoutinePlans(
  File(routinePlansFile).readAsStringSync(),
);

/// Runs the whole app on a small phone screen.
Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  AppDatabase? database,
  FakeRemoteTables? remote,
}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = database ?? createTestDatabase();
  if (database == null) addTearDown(data.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        exerciseCatalogProvider.overrideWith((ref) => testCatalog),
        routinePlansProvider.overrideWith((ref) => testPlans),
        databaseProvider.overrideWith(
          (ref) => ref.watch(currentUserProvider) == null ? null : data,
        ),
        remoteTablesProvider.overrideWithValue(remote ?? FakeRemoteTables()),
      ],
      child: const GymoraApp(),
    ),
  );
  await tester.pumpAndSettle();
}
