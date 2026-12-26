import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/auth/domain/auth_failure.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';

final _emailField = find.widgetWithText(TextField, 'Tu correo');
final _codeField = find.widgetWithText(TextField, 'Código');
final _googleButton = find.text('Continuar con Google');
final _todayTab = find.byType(NavigationBar);

Future<void> _submitEmail(WidgetTester tester, String email) async {
  await tester.enterText(_emailField, email);
  await tester.tap(find.text('Enviarme un código'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('signs in with an emailed code', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth);
    expect(_todayTab, findsNothing);

    await _submitEmail(tester, ' Ana@Example.com ');
    expect(auth.sentCodes, ['ana@example.com']);
    expect(find.textContaining('ana@example.com'), findsOneWidget);

    await tester.enterText(_codeField, FakeAuthRepository.validCode);
    await tester.pumpAndSettle();
    expect(_todayTab, findsOneWidget);
  });

  testWidgets('a wrong code shows an error and can be retried', (tester) async {
    await pumpApp(tester, FakeAuthRepository());
    await _submitEmail(tester, 'ana@example.com');

    await tester.enterText(_codeField, '000000');
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.invalidCode.message), findsOneWidget);
    expect(find.text('000000'), findsNothing);

    await tester.enterText(_codeField, FakeAuthRepository.validCode);
    await tester.pumpAndSettle();
    expect(_todayTab, findsOneWidget);
  });

  testWidgets('an invalid email is rejected without sending', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth);

    await _submitEmail(tester, 'ana@example');
    expect(find.text(AuthFailure.invalidEmail.message), findsOneWidget);
    expect(auth.sentCodes, isEmpty);
  });

  testWidgets('being offline keeps the email screen open', (tester) async {
    final auth = FakeAuthRepository()..nextFailure = AuthFailure.offline;
    await pumpApp(tester, auth);

    await _submitEmail(tester, 'ana@example.com');
    expect(find.text(AuthFailure.offline.message), findsOneWidget);
    expect(_emailField, findsOneWidget);
  });

  testWidgets('a code can be resent after one minute', (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth);
    await _submitEmail(tester, 'ana@example.com');

    await tester.tap(find.textContaining('Reenviar código en'));
    await tester.pump();
    expect(auth.sentCodes, hasLength(1));

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Reenviar código'));
    await tester.pump();
    expect(auth.sentCodes, hasLength(2));
    expect(find.textContaining('Reenviar código en'), findsOneWidget);
  });

  testWidgets('signs in with Google', (tester) async {
    await pumpApp(tester, FakeAuthRepository());

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();
    expect(_todayTab, findsOneWidget);
  });

  testWidgets('canceling Google shows no error', (tester) async {
    final auth = FakeAuthRepository()..nextFailure = AuthFailure.canceled;
    await pumpApp(tester, auth);

    await tester.tap(_googleButton);
    await tester.pumpAndSettle();
    expect(find.text(AuthFailure.canceled.message), findsNothing);
    expect(_googleButton, findsOneWidget);
  });

  testWidgets('Google is hidden until it is configured', (tester) async {
    await pumpApp(tester, FakeAuthRepository(supportsGoogle: false));
    expect(_googleButton, findsNothing);
    expect(_emailField, findsOneWidget);
  });

  testWidgets('signing out returns to the sign-in screen', (tester) async {
    await pumpApp(tester, FakeAuthRepository(currentUser: testUser));

    await tester.tap(find.byTooltip('Tu cuenta'));
    await tester.pumpAndSettle();
    expect(find.text(testUser.email), findsOneWidget);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(_todayTab, findsNothing);
    expect(_emailField, findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('sign-in is readable in ${brightness.name} mode, large text', (
      tester,
    ) async {
      tester.platformDispatcher
        ..platformBrightnessTestValue = brightness
        ..textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, FakeAuthRepository());

      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
