import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:gymora/core/database/app_database.dart';

/// An empty database in memory.
AppDatabase createTestDatabase() {
  // Tests open several to act as different phones.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      // Widget tests fail when a stream leaves a timer behind.
      closeStreamsSynchronously: true,
    ),
  );
}
