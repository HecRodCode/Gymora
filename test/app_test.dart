import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/app.dart';
import 'package:material_ui/material_ui.dart';

const _tabs = {
  'Hoy': 'Sin rutina para hoy',
  'Calendario': 'Semana sin planear',
  'Progreso': 'Todavía no hay datos',
  'Ejercicios': 'Catálogo vacío',
};

Finder _destination(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const GymoraApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts on Today and shows the date in Spanish', (tester) async {
    await _pumpApp(tester);

    expect(find.text(_tabs['Hoy']!), findsOneWidget);
    expect(
      find.textContaining(
        RegExp('^(Lunes|Martes|Miércoles|Jueves|Viernes|Sábado|Domingo), '),
      ),
      findsOneWidget,
    );
  });

  testWidgets('each destination opens its own tab', (tester) async {
    await _pumpApp(tester);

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
        await _pumpApp(tester);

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
