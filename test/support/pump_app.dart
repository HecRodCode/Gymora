import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/app.dart';
import 'package:gymora/features/auth/presentation/auth_providers.dart';

import 'fake_auth_repository.dart';

/// Runs the whole app on a small phone screen.
Future<void> pumpApp(WidgetTester tester, FakeAuthRepository auth) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const GymoraApp(),
    ),
  );
  await tester.pumpAndSettle();
}
