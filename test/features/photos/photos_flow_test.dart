import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/files/photo_files.dart';
import 'package:gymora/features/photos/data/photo_camera.dart';
import 'package:gymora/features/photos/data/photo_repository.dart';
import 'package:gymora/features/photos/domain/progress_photo.dart';
import 'package:gymora/features/photos/presentation/photo_frame.dart';
import 'package:gymora/features/photos/presentation/photo_text.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_device.dart';
import '../../support/fake_photo_camera.dart';
import '../../support/pump_app.dart';
import '../../support/test_database.dart';

void main() {
  late AppDatabase database;
  late Directory storage;
  late PhotoRepository repository;
  late FakePhotoCamera camera;
  late FakeDevice device;
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1, 5);

  setUp(() {
    database = createTestDatabase();
    storage = Directory.systemTemp.createTempSync('gymora');
    repository = PhotoRepository(
      database,
      PhotoFiles(storage, userId: testUser.id),
    );
    camera = FakePhotoCamera();
    device = FakeDevice();
  });
  tearDown(() async {
    await database.close();
    storage.deleteSync(recursive: true);
    camera.dispose();
  });

  // The database finishes some of its work outside the simulated clock.
  Future<void> photograph(
    WidgetTester tester,
    DateTime day, [
    List<PhotoPose> poses = PhotoPose.values,
  ]) => tester.runAsync(() async {
    final picture = File('${storage.path}/before.jpg')
      ..writeAsStringSync('before');
    await repository.save([
      for (final pose in poses)
        TakenPhoto(pose: pose, takenAt: day, file: picture),
    ]);
  });

  Future<Map<PhotoPose, String>> savedThisMonth(WidgetTester tester) async {
    final photos = await tester.runAsync(() => repository.watchAll().first);
    return {
      for (final photo in photos!)
        if (photo.day.month == now.month)
          photo.pose: repository.fileOf(photo).readAsStringSync(),
    };
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    await pumpApp(
      tester,
      FakeAuthRepository(currentUser: testUser),
      database: database,
      storage: storage,
      camera: camera,
      device: device,
    );
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Fotos'));
  }

  /// Lets the countdown go on, second by second.
  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var second = 0; second < seconds; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
  }

  Finder repeat(PhotoPose pose) =>
      find.bySemanticsLabel('Repetir la foto ${pose.title.toLowerCase()}');

  testWidgets('takes the three photos touching the phone once', (tester) async {
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    expect(find.text('Cómo tomarlas'), findsOneWidget);
    expect(camera.open, 0, reason: 'first it explains what the camera is for');

    await tap(tester, find.text('Abrir la cámara'));
    expect(camera.open, 1);
    expect(device.isScreenOn, isTrue);
    await tester.tap(find.text('5 s'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await tester.pump();
    expect(find.text('5'), findsOneWidget);
    expect(find.text('De frente'), findsOneWidget);

    await wait(tester, 4);
    expect(device.beeps, '...', reason: 'the last three seconds');
    expect(camera.taken, 0);
    await wait(tester, 1);
    expect(camera.taken, 1);
    expect(find.text('De lado'), findsOneWidget);
    await wait(tester, 5);
    expect(find.text('De espalda'), findsOneWidget);
    await wait(tester, 5);
    expect(device.beeps, '...-...-...-');
    expect(find.text('¿Quedaron bien?'), findsOneWidget);
    expect(camera.open, 0, reason: 'it is not needed anymore');

    await tap(tester, find.text('Guardar'));
    expect(find.byType(PhotoImage), findsNWidgets(3));
    expect(find.textContaining('Las próximas te tocan el'), findsOneWidget);
    expect(await savedThisMonth(tester), {
      PhotoPose.front: 'photo 1',
      PhotoPose.side: 'photo 2',
      PhotoPose.back: 'photo 3',
    });
    expect(device.isScreenOn, isFalse);
    expect(camera.files, isEmpty, reason: 'the temporary ones are deleted');
  });

  testWidgets('repeats one before saving', (tester) async {
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    await tap(tester, find.text('Abrir la cámara'));
    await tester.tap(find.text('3 s'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await wait(tester, 9);

    await tap(tester, repeat(PhotoPose.side));
    expect(find.text('De lado'), findsOneWidget);
    // It can also stay as it was.
    await tap(tester, find.byTooltip('Cerrar'));
    expect(find.text('¿Quedaron bien?'), findsOneWidget);

    await tap(tester, repeat(PhotoPose.side));
    await tester.tap(find.text('Empezar'));
    await wait(tester, 3);
    await tap(tester, find.text('Guardar'));
    expect(await savedThisMonth(tester), {
      PhotoPose.front: 'photo 1',
      PhotoPose.side: 'photo 4',
      PhotoPose.back: 'photo 3',
    });
  });

  testWidgets('takes only the ones that are missing', (tester) async {
    await photograph(tester, now, [PhotoPose.front, PhotoPose.back]);
    await open(tester);
    await tap(tester, find.text('Tomar la que falta'));
    expect(find.text('De lado'), findsOneWidget);
    await tester.tap(find.text('3 s'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await wait(tester, 3);
    expect(find.text('¿Quedó bien?'), findsOneWidget);
    await tap(tester, find.text('Guardar'));
    expect(await savedThisMonth(tester), {
      PhotoPose.front: 'before',
      PhotoPose.side: 'photo 1',
      PhotoPose.back: 'before',
    });
  });

  testWidgets('asks before leaving without saving', (tester) async {
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    await tap(tester, find.text('Abrir la cámara'));
    await tester.tap(find.text('3 s'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await wait(tester, 9);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Seguir aquí'));
    expect(find.text('¿Quedaron bien?'), findsOneWidget);
    await tap(tester, find.byTooltip('Cerrar'));
    await tap(tester, find.text('Salir'));
    expect(find.text('Tus fotos'), findsOneWidget);
    expect(await savedThisMonth(tester), isEmpty);
    expect(camera.files, isEmpty);
  });

  testWidgets('stops when the app is hidden and comes back', (tester) async {
    await photograph(tester, lastMonth);
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    await tester.tap(find.text('Empezar'));
    await wait(tester, 2);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(minutes: 1));
    expect(camera.open, 0);
    expect(camera.taken, 0);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(camera.open, 1);
    expect(find.text('Empezar'), findsOneWidget);
    await tap(tester, find.byTooltip('Cerrar'));
    expect(camera.open, 0);
  });

  testWidgets('explains how to allow the camera', (tester) async {
    camera.failure = CameraFailure.denied;
    await photograph(tester, lastMonth);
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    await tap(tester, find.text('Abrir ajustes'));
    expect(device.openedSettings, isTrue);

    camera.failure = null;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Falta el permiso de la cámara'), findsNothing);
    expect(camera.open, 1);
  });

  testWidgets('switches to the other camera', (tester) async {
    await photograph(tester, lastMonth);
    await open(tester);
    await tap(tester, find.text('Tomar fotos'));
    expect(camera.isMirrored, isTrue);
    await tap(tester, find.byTooltip('Cambiar de cámara'));
    expect(camera.isMirrored, isFalse);
    expect(camera.open, 1);
  });

  testWidgets('only this month can be repeated', (tester) async {
    await photograph(tester, lastMonth, [PhotoPose.front]);
    await photograph(tester, now);
    await open(tester);

    await tap(tester, find.byType(PhotoImage).last);
    expect(find.text(photoFullDay(lastMonth)), findsOneWidget);
    expect(find.text('Repetir'), findsNothing);
    await tap(tester, find.byTooltip('Borrar'));
    await tap(tester, find.widgetWithText(TextButton, 'Borrar'));
    expect(find.byType(PhotoImage), findsNWidgets(3));

    await tap(tester, find.byType(PhotoImage).last);
    await tap(tester, find.text('Repetir'));
    expect(find.text('De espalda'), findsOneWidget);
    await tester.tap(find.text('3 s'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await wait(tester, 3);
    await tap(tester, find.text('Guardar'));
    expect((await savedThisMonth(tester))[PhotoPose.back], 'photo 1');
  });

  testWidgets('compares the first month with the last one', (tester) async {
    final before = DateTime(now.year, now.month - 3, 10);
    await photograph(tester, before, [PhotoPose.front, PhotoPose.side]);
    await photograph(tester, lastMonth, [PhotoPose.front]);
    await photograph(tester, now, [PhotoPose.front]);
    await open(tester);
    await tap(tester, find.text('Comparar meses'));
    expect(find.text(photoMonth(before)), findsOneWidget);
    expect(find.text(photoMonth(now)), findsOneWidget);

    await tap(tester, find.text(photoMonth(before)));
    await tester.tap(find.byType(ListTile).at(1));
    await tester.pumpAndSettle();
    expect(find.text(photoMonth(lastMonth)), findsOneWidget);
    expect(find.text(photoMonth(before)), findsNothing);

    await tap(tester, find.text('Lado'));
    expect(find.text('Falta otro mes'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the photos are readable in ${brightness.name} mode with large text',
      (tester) async {
        tester.platformDispatcher
          ..platformBrightnessTestValue = brightness
          ..textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        Future<void> check(String screen, {double height = 5000}) async {
          tester.view.physicalSize = Size(360, height);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: screen);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await open(tester);
        await check('empty');
        await tap(tester, find.text('Tomar fotos'));
        await check('guide');
        await check('guide on a small phone', height: 640);
        await tap(tester, find.text('Abrir la cámara'));
        await check('camera', height: 640);
        await tester.tap(find.text('3 s'));
        await tester.pump();
        await tester.tap(find.text('Empezar'));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await wait(tester, 9);
        await check('review', height: 640);
        await tap(tester, find.text('Guardar'));
        await tester.runAsync(() async {});
        await photograph(tester, lastMonth);
        await check('photos');
        await tap(tester, find.byType(PhotoImage).first);
        await check('photo', height: 640);
        await tap(tester, find.byType(BackButton));
        await tap(tester, find.text('Comparar meses'));
        await check('comparison');
        semantics.dispose();
      },
    );
  }
}
