import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// The data on the phone. Screens read and write here, with or without a
/// connection, and `SyncService` keeps it equal to Supabase.
@DriftDatabase(
  tables: [
    Routines,
    RoutineExercises,
    PlannedWorkouts,
    WorkoutSessions,
    WorkoutSets,
    BodyWeights,
    ProgressPhotos,
    Settings,
    SyncCursors,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Every account has its own file, so their data never mixes.
  AppDatabase.forUser(String userId)
    : super(driftDatabase(name: 'gymora_$userId'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(workoutSessions);
        await migrator.createTable(workoutSets);
      }
      if (from < 3) await migrator.createTable(plannedWorkouts);
      if (from < 4) await migrator.createTable(bodyWeights);
      if (from < 5) await migrator.createTable(progressPhotos);
      if (from < 6) await migrator.createTable(settings);
    },
  );

  /// Parents go before their children: Supabase checks the references.
  late final List<TableInfo> syncedTables = [
    routines,
    routineExercises,
    plannedWorkouts,
    workoutSessions,
    workoutSets,
    bodyWeights,
    progressPhotos,
    settings,
  ];
}
