import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_auth_repository.dart';
import 'support/pump_app.dart';

const _tabs = {
  'Hoy': 'Aún no tienes rutinas',
  'Calendario': 'Rutinas listas',
  'Progreso': 'Tu peso',
  'Ejercicios': 'Aperturas de pecho',
  'Tu cuenta': 'Ajustes',
};

Future<void> _pumpSignedIn(WidgetTester tester) =>
    pumpApp(tester, FakeAuthRepository(currentUser: testUser));

void main() {
  testWidgets('starts on Today and shows the date in Spanish', (tester) async {
    await _pumpSignedIn(tester);

    expect(find.text(_tabs['Hoy']!), findsOneWidget);
    expect(
      find.textContaining(
        RegExp('^(Lunes|Martes|Miércoles|Jueves|Viernes|Sábado|Domingo), '),
      ),
      findsOneWidget,
    );
  });

  testWidgets('each destination opens its own tab', (tester) async {
    await _pumpSignedIn(tester);

    for (final MapEntry(key: label, value: content) in _tabs.entries) {
      await tester.tap(tabNamed(label));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget, reason: label);
    }
  });

  testWidgets('screen readers say the name of each tab', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpSignedIn(tester);

    for (final label in _tabs.keys) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.bySemanticsLabel(RegExp('^$label')),
        ),
        findsWidgets,
        reason: label,
      );
    }
    semantics.dispose();
  });

  testWidgets('the navigation bar floats with buttons and with gestures', (
    tester,
  ) async {
    await _pumpSignedIn(tester);
    for (final (system, space) in [(0.0, 12), (24.0, 24), (48.0, 60)]) {
      tester.view
        ..padding = FakeViewPadding(bottom: system)
        ..viewPadding = FakeViewPadding(bottom: system);
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(NavigationBar));
      expect(640 - bar.bottom, space, reason: 'system area of $system');
      expect(bar.height, 60, reason: 'system area of $system');
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'tabs are readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        await _pumpSignedIn(tester);

        for (final label in _tabs.keys) {
          await tester.tap(tabNamed(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: label);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        }
        semantics.dispose();
      },
    );
  }
}
