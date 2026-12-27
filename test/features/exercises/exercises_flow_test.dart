import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/exercises/presentation/exercise_screen.dart';
import 'package:gymora/features/exercises/presentation/exercise_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';

Future<void> _openCatalog(WidgetTester tester) async {
  await pumpApp(tester, FakeAuthRepository(currentUser: testUser));
  await tester.tap(find.text('Ejercicios'));
  await tester.pumpAndSettle();
}

Future<void> _openExercise(WidgetTester tester, String name) async {
  await _openCatalog(tester);
  await tester.enterText(find.byType(TextField), name);
  await tester.pumpAndSettle();
  final tile = find.widgetWithText(ExerciseTile, name);
  await tester.scrollUntilVisible(
    tile,
    100,
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          ),
        )
        .first,
  );
  await Scrollable.ensureVisible(tester.element(tile), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
  expect(find.byType(ExerciseScreen), findsOneWidget);
}

bool _isSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

void main() {
  testWidgets('searches and filters the catalog', (tester) async {
    await _openCatalog(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Pecho'));
    await tester.pumpAndSettle();
    expect(find.text('Aperturas de pecho'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sentadilla');
    await tester.pumpAndSettle();
    expect(find.text('Sin resultados'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Sentadilla'), findsOneWidget);

    await tester.tap(find.byTooltip('Borrar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('Aperturas de pecho'), findsOneWidget);
  });

  testWidgets('shows how to do an exercise and goes back', (tester) async {
    await _openExercise(tester, 'Remo inclinado');

    expect(find.text('Mancuernas · repeticiones por lado'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Errores comunes'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Errores comunes'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Con guía en español'), findsOneWidget);
  });

  testWidgets('changes the method inside the exercise', (tester) async {
    await _openExercise(tester, 'Curl femoral');
    expect(_isSelected(tester, 'Sentado'), isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, 'De pie'));
    await tester.pumpAndSettle();

    expect(_isSelected(tester, 'De pie'), isTrue);
    expect(find.text('Máquina · repeticiones por lado'), findsOneWidget);
  });

  testWidgets('explains the position with pictures and hides the text', (
    tester,
  ) async {
    await _openExercise(tester, 'Plancha');
    final list = find.byType(Scrollable).last;

    await tester.scrollUntilVisible(
      find.text('4. Pies'),
      300,
      scrollable: list,
    );
    await tester.scrollUntilVisible(
      find.text('Explicación completa'),
      300,
      scrollable: list,
    );
    expect(find.textContaining('respira normal'), findsNothing);

    await tester.ensureVisible(find.text('Explicación completa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explicación completa'));
    await tester.pumpAndSettle();
    expect(find.textContaining('respira normal'), findsOneWidget);
  });

  testWidgets('the navigation bar does not cover the end of an exercise', (
    tester,
  ) async {
    await _openExercise(tester, 'Plancha');

    await tester.fling(
      find.byType(ListView).last,
      const Offset(0, -5000),
      9000,
    );
    await tester.pumpAndSettle();

    expect(
      tester.getBottomLeft(find.text('Explicación completa')).dy,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  testWidgets('plays the movement until it is paused', (tester) async {
    await _openExercise(tester, 'Hip thrust');
    final wasAtStart = _isSelected(tester, 'Inicio');

    await tester.pump(const Duration(milliseconds: 1400));
    expect(_isSelected(tester, 'Inicio'), !wasAtStart);

    await tester.ensureVisible(find.text('Final'));
    await tester.pump();
    await tester.tap(find.text('Final'));
    await tester.pump(const Duration(seconds: 5));
    expect(_isSelected(tester, 'Final'), isTrue);
    expect(find.byTooltip('Reproducir'), findsOneWidget);
  });

  testWidgets('starts paused when the phone asks for less motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _openExercise(tester, 'Hip thrust');

    await tester.pump(const Duration(seconds: 5));
    expect(_isSelected(tester, 'Inicio'), isTrue);
  });

  testWidgets('shows exercises that have no guide yet', (tester) async {
    await _openExercise(tester, 'Ab Roller');

    expect(find.text('Cómo se hace'), findsOneWidget);
    expect(find.text('Errores comunes'), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'an exercise is readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        await _openExercise(tester, 'Plancha');

        for (var i = 0; i < 6; i++) {
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await tester.drag(find.byType(ListView).last, const Offset(0, -400));
          await tester.pumpAndSettle();
        }
        semantics.dispose();
      },
    );
  }
}
