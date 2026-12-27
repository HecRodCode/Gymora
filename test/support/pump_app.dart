import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/app.dart';
import 'package:gymora/features/auth/presentation/auth_providers.dart';
import 'package:gymora/features/exercises/data/exercise_catalog.dart';
import 'package:gymora/features/exercises/domain/exercise.dart';
import 'package:gymora/features/exercises/presentation/exercise_providers.dart';

import 'fake_auth_repository.dart';

/// The catalog that ships with the app, read without the asset bundle.
final List<Exercise> testCatalog = parseExerciseCatalog(
  File('assets/exercises/catalog.json').readAsStringSync(),
  File('assets/exercises/guides_es.json').readAsStringSync(),
);

/// Runs the whole app on a small phone screen.
Future<void> pumpApp(WidgetTester tester, FakeAuthRepository auth) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        exerciseCatalogProvider.overrideWith((ref) => testCatalog),
      ],
      child: const GymoraApp(),
    ),
  );
  await tester.pumpAndSettle();
}
