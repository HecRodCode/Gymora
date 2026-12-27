import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_auth_repository.dart';
import '../support/fake_device.dart';
import '../support/pump_app.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    Brightness? phone,
    FakeDevice? device,
  }) async {
    if (phone != null) {
      tester.platformDispatcher.platformBrightnessTestValue = phone;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      device: device,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Color background(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(NavigationBar)))
          .scaffoldBackgroundColor;

  testWidgets('the button switches between white and black', (tester) async {
    await open(tester);
    expect(background(tester), AppColors.white);

    await tap(tester, find.byTooltip('Usar modo oscuro'));
    expect(background(tester), AppColors.black);
    // The clock of the phone has to be readable over it.
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);

    await tap(tester, find.byTooltip('Usar modo claro'));
    expect(background(tester), AppColors.white);
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('Android opens the app with the same colors', (tester) async {
    final device = FakeDevice();
    await open(tester, device: device);
    expect(device.openingTheme, 'system');

    await tap(tester, find.byTooltip('Usar modo oscuro'));
    expect(device.openingTheme, 'dark');
  });

  testWidgets('the button is in every tab', (tester) async {
    await open(tester);
    for (final tab in [
      'Calendario',
      'Progreso',
      'Hoy',
      'Ejercicios',
      'Tu cuenta',
    ]) {
      await tap(tester, tabNamed(tab));
      expect(
        find.byTooltip('Usar modo oscuro').hitTestable(),
        findsOneWidget,
        reason: tab,
      );
    }
  });

  testWidgets('follows the phone until another one is chosen', (tester) async {
    await open(tester, phone: Brightness.dark);
    expect(background(tester), AppColors.black);

    await tap(tester, tabNamed('Tu cuenta'));
    await tap(tester, find.text('Automático'));
    await tap(tester, find.text('Claro'));
    expect(background(tester), AppColors.white);

    await tap(tester, find.text('Automático'));
    expect(background(tester), AppColors.black);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the account is readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        final semantics = tester.ensureSemantics();
        await open(tester, phone: brightness);
        for (final next in [tabNamed('Tu cuenta'), find.text('Tema')]) {
          await tester.ensureVisible(next);
          await tester.pumpAndSettle();
          await tap(tester, next);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }
        expect(find.text('Oscuro').hitTestable(), findsOneWidget);
        semantics.dispose();
      },
    );
  }
}
