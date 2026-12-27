import 'package:drift/drift.dart';

/// Columns that the tables shared with Supabase have in common. The other
/// columns match the ones in `supabase/migrations`.
mixin SyncedTable on Table {
  /// Created on the phone, so that rows can be saved offline.
  TextColumn get id => text()();

  /// Rows are kept after deleting them so that every device finds out.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Microseconds of the last change that is not uploaded yet, null when there
  /// is none. Only exists on the phone.
  IntColumn get changedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RoutineRow')
class Routines extends Table with SyncedTable {
  TextColumn get name => text()();
  IntColumn get position => integer()();
}

@DataClassName('RoutineExerciseRow')
class RoutineExercises extends Table with SyncedTable {
  TextColumn get routineId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get position => integer()();
  IntColumn get targetSets => integer()();
  IntColumn get targetReps => integer()();
}

@DataClassName('PlannedWorkoutRow')
class PlannedWorkouts extends Table with SyncedTable {
  TextColumn get routineId => text()();

  /// Day on the phone, as `yyyy-MM-dd`.
  TextColumn get plannedOn => text()();
}

@DataClassName('WorkoutSessionRow')
class WorkoutSessions extends Table with SyncedTable {
  TextColumn get routineId => text().nullable()();

  /// Day on the phone, as `yyyy-MM-dd`.
  TextColumn get performedOn => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
}

@DataClassName('WorkoutSetRow')
class WorkoutSets extends Table with SyncedTable {
  TextColumn get sessionId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get setNumber => integer()();
  IntColumn get reps => integer()();
  RealColumn get weightKg => real()();
}

@DataClassName('BodyWeightRow')
class BodyWeights extends Table with SyncedTable {
  /// Day on the phone, as `yyyy-MM-dd`.
  TextColumn get measuredOn => text()();
  RealColumn get weightKg => real()();
}

/// The picture of each row is a file with its id, see `PhotoFiles`.
@DataClassName('ProgressPhotoRow')
class ProgressPhotos extends Table with SyncedTable {
  /// `front`, `side` or `back`.
  TextColumn get pose => text()();

  /// Day on the phone, as `yyyy-MM-dd`.
  TextColumn get takenOn => text()();
  DateTimeColumn get takenAt => dateTime()();
}

@DataClassName('SettingRow')
class Settings extends Table with SyncedTable {
  /// Of the group, such as `reminders`.
  TextColumn get name => text()();

  /// Its values, as JSON.
  TextColumn get value => text()();
}

/// How far each table has been downloaded.
class SyncCursors extends Table {
  TextColumn get table_ => text().named('table_name')();

  /// Newest `updated_at` received, as the server wrote it.
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {table_};
}
