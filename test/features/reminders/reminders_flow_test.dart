import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/core/router/app_routes.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/calendar/presentation/week_plan_screen.dart';
import 'package:gymora/features/photos/presentation/photo_camera_screen.dart';
import 'package:gymora/features/progress/data/body_weight_repository.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/reminders/data/reminder_settings_store.dart';
import 'package:gymora/features/reminders/domain/reminder.dart';
import 'package:gymora/features/reminders/domain/reminder_settings.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/routines/domain/routine.dart';
import 'package:gymora/features/routines/presentation/routine_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_phone_notifications.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

final _abs = Routine(
  name: 'Abdomen',
  exercises: [RoutineExercise(exerciseId: 'Plank', sets: 3, reps: 30)],
);

const _question = '¿Te avisamos los días que te toca gym?';
const _on = ReminderSettings(isOn: true);

void main() {
  late AppDatabase database;
  late Directory storage;
  late FakePhoneNotifications notifications;
  final tomorrow = DateTime.now().dateOnly.plusDays(1);

  setUp(() {
    database = createTestDatabase();
    storage = Directory.systemTemp.createTempSync('gymora');
    notifications = FakePhoneNotifications();
  });
  tearDown(() async {
    await database.close();
    storage.deleteSync(recursive: true);
  });

  // The database finishes some of its work outside the simulated clock.
  Future<void> prepare(WidgetTester tester, {List<DateTime>? planned}) =>
      tester.runAsync(() async {
        await RoutineRepository(database).save([_abs]);
        await PlanRepository(database, userId: testUser.id).save({
          for (final day in planned ?? [tomorrow]) day: _abs.id,
        });
      });

  Future<FakeAuthRepository> open(
    WidgetTester tester, {
    ReminderSettings settings = const ReminderSettings(),
  }) async {
    final auth = FakeAuthRepository(currentUser: testUser);
    await pumpApp(
      tester,
      auth,
      database: database,
      storage: storage,
      notifications: notifications,
      reminders: settings,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    return auth;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  ReminderSettings saved() => ReminderSettingsStore(storage).read();

  testWidgets('asks once in Today and schedules the gym days', (tester) async {
    await prepare(tester);
    await open(tester);
    expect(find.text(_question), findsOneWidget);
    expect(notifications.scheduled, isEmpty);

    await tap(tester, find.text('Sí, avísame'));
    expect(find.text(_question), findsNothing);
    expect(notifications.isAllowed, isTrue);
    expect(saved().isOn, isTrue);
    final gym = notifications.scheduled.firstWhere(
      (one) => one.title == 'Hoy toca Abdomen',
    );
    expect(gym.at, tomorrow.atMinute(6 * 60));
    expect(gym.body, '1 ejercicio. Míralo antes de ir.');
    expect(gym.picture, 'assets/exercises/muscles/abdominals.webp');
    expect(File(gym.picture!).existsSync(), isTrue);
    expect(
      notifications.titles,
      containsAll(['¿Entrenaste hoy?', 'Hoy toca pesarte']),
    );
    final ids = {for (final one in notifications.scheduled) one.id};
    expect(ids, hasLength(notifications.scheduled.length));
  });

  testWidgets('does not insist after a no', (tester) async {
    await prepare(tester);
    await open(tester);
    await tap(tester, find.text('Ahora no'));
    expect(find.text(_question), findsNothing);
    expect(saved().isOn, isFalse);
    expect(notifications.scheduled, isEmpty);
    expect(notifications.isAllowed, isFalse);
  });

  testWidgets('asks when the week is saved', (tester) async {
    await prepare(tester, planned: []);
    await open(tester);
    expect(find.text(_question), findsNothing, reason: 'nothing is planned');
    await tap(tester, find.text('Calendario'));
    await tap(tester, find.text('Planear la semana'));
    await tap(tester, find.text('Guardar semana'));
    expect(find.text(_question), findsOneWidget);
    await tap(tester, find.text('Sí, avísame'));
    expect(find.byType(WeekPlanScreen), findsNothing);
    expect(notifications.titles, contains('Hoy toca Abdomen'));
  });

  testWidgets('says what to do without the permission', (tester) async {
    notifications.willAllow = false;
    await prepare(tester);
    await open(tester);
    await tester.ensureVisible(find.text('Sí, avísame'));
    await tester.tap(find.text('Sí, avísame'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Sin el permiso no llegan'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    await tap(tester, find.byTooltip('Tu cuenta'));
    await tap(tester, find.text('Avisos'));
    await tap(tester, find.text('Dar permiso'));
    expect(notifications.openedSettings, isTrue);

    // Allowed in the settings of the phone.
    notifications.isAllowed = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Falta el permiso'), findsNothing);
  });

  testWidgets('forgets a day as soon as it is recorded', (tester) async {
    final today = DateTime.now().dateOnly;
    await prepare(tester, planned: [today]);
    await open(tester, settings: _on);
    expect(notifications.titles, contains('¿Entrenaste hoy?'));
    await tap(tester, find.text('Empezar'));
    expect(notifications.titles, contains('¿Entrenaste hoy?'));
    expect(notifications.titles, isNot(contains('Hoy toca Abdomen')));
    await tap(tester, find.byTooltip('Marcar Plancha'));
    expect(notifications.titles, isNot(contains('¿Entrenaste hoy?')));
  });

  testWidgets('removes them when the user signs out', (tester) async {
    await prepare(tester);
    final auth = await open(tester, settings: _on);
    expect(notifications.scheduled, isNotEmpty);
    await auth.signOut();
    await tester.pumpAndSettle();
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('each one can be turned off and moved', (tester) async {
    await prepare(tester);
    await open(tester, settings: _on);
    await tap(tester, find.byTooltip('Tu cuenta'));
    await tap(tester, find.text('Avisos'));
    expect(find.text('A las 6:00, los días que planeaste.'), findsOneWidget);

    await tap(tester, find.text('Hora a la que vas'));
    await tester.tap(
      find.byTooltip('Cambiar al modo de introducción de texto'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '18');
    await tester.enterText(find.byType(TextField).last, '30');
    await tap(tester, find.text('Aceptar'));
    expect(find.text('A las 17:30, los días que planeaste.'), findsOneWidget);
    expect(
      notifications.scheduled
          .firstWhere((one) => one.title == 'Hoy toca Abdomen')
          .at,
      tomorrow.atMinute(17 * 60 + 30),
    );

    await tap(tester, find.text('Qué te toca hoy'));
    expect(notifications.titles, isNot(contains('Hoy toca Abdomen')));
    expect(notifications.titles, contains('¿Entrenaste hoy?'));

    await tap(tester, find.text('Sábado'));
    await tap(tester, find.text('Miércoles'));
    expect(saved().weightWeekday, DateTime.wednesday);
    expect(
      notifications.scheduled
          .firstWhere((one) => one.title == 'Hoy toca pesarte')
          .at
          .weekday,
      DateTime.wednesday,
    );
    expect(saved().off, {ReminderKind.gym});

    await tester.scrollUntilVisible(find.text('Recibir avisos'), -200);
    await tap(tester, find.text('Recibir avisos'));
    expect(notifications.scheduled, isEmpty);
    expect(find.text('Hora a la que vas'), findsNothing);
  });

  testWidgets('touching one opens what it is about', (tester) async {
    await prepare(tester);
    await tester.runAsync(
      () => BodyWeightRepository(
        database,
        userId: testUser.id,
      ).save(BodyWeight(day: tomorrow.plusDays(-9), kg: 71.5)),
    );
    await open(tester, settings: _on);
    Future<void> touch(String location) async {
      notifications.touch(location);
      await tester.pumpAndSettle();
    }

    await touch(
      notifications.scheduled
          .firstWhere((one) => one.title == 'Hoy toca Abdomen')
          .location,
    );
    expect(find.byType(RoutineScreen), findsOneWidget);

    await touch(AppRoutes.weekPlan);
    expect(find.byType(WeekPlanScreen), findsOneWidget);

    await touch(AppRoutes.takePhotos);
    expect(find.byType(PhotoCameraScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();

    // Twice, and it only asks when it is touched.
    for (var i = 0; i < 2; i++) {
      await tap(tester, find.text('Fotos'));
      await touch(AppRoutes.recordWeight);
      expect(find.widgetWithText(TextField, '71,5'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
    }
    await tap(tester, find.text('Hoy'));
    await tap(tester, find.text('Progreso'));
    expect(find.byType(TextField), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the reminders are readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen, {double height = 3000}) async {
          tester.view.physicalSize = Size(360, height);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        notifications.willAllow = false;
        await prepare(tester);
        await open(tester);
        await check('question');
        await tap(tester, find.text('Sí, avísame'));
        await tester.pump(const Duration(seconds: 10));
        await tap(tester, find.byTooltip('Tu cuenta'));
        await check('account', height: 640);
        await tap(tester, find.text('Avisos'));
        await check('reminders');
        semantics.dispose();
      },
    );
  }
}
