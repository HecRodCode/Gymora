import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_auth_repository.dart';
import 'support/pump_app.dart';

const _tabs = {
  'Hoy': 'Sin rutina para hoy',
  'Calendario': 'Semana sin planear',
  'Progreso': 'Todavía no hay datos',
  'Ejercicios': 'Con guía en español',
};

Finder _destination(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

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
      await tester.tap(_destination(label));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget, reason: label);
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
          await tester.tap(_destination(label));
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
