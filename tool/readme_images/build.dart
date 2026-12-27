// Draws the banner and the screenshots of the README with the app itself and
// sample data:
//
//     flutter test tool/readme_images/build.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/core/database/app_database.dart';
import 'package:gymora/core/day.dart';
import 'package:gymora/core/theme/app_colors.dart';
import 'package:gymora/core/widgets/app_logo.dart';
import 'package:gymora/features/calendar/data/plan_repository.dart';
import 'package:gymora/features/progress/data/body_weight_repository.dart';
import 'package:gymora/features/progress/domain/body_weight.dart';
import 'package:gymora/features/routines/data/routine_repository.dart';
import 'package:gymora/features/workouts/data/workout_repository.dart';
import 'package:gymora/features/workouts/domain/workout.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/fake_auth_repository.dart';
import '../../test/support/pump_app.dart';
import '../../test/support/test_database.dart';

const _output = 'docs/images';

/// What it needs, in the README under the banner. They are not from a website
/// because GitHub cannot always load them.
const _badges = {
  'android': _Badge('Android', '7+'),
  'flutter': _Badge('Flutter', '3.50+'),
  'supabase': _Badge('Supabase', 'PostgreSQL'),
  'license': _Badge('Licencia', 'MIT', color: AppColors.yellow),
};

/// The ones of the README, and in which mode.
const _screenshots = {
  'today': Brightness.light,
  'workout': Brightness.light,
  'exercise': Brightness.light,
  'warm-up': Brightness.light,
  'calendar': Brightness.dark,
  'weight': Brightness.dark,
  'training': Brightness.dark,
  'photos': Brightness.dark,
};

const _screen = Size(360, 780);
const _statusBar = 30.0;
const _pixelRatio = 1.5;

final _screens = <(String, Brightness), ui.Image>{};

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    await _loadFont('Roboto', [
      for (final weight in ['Regular', 'Medium', 'Bold'])
        '$fonts/Roboto-$weight.ttf',
    ]);
    await _loadFont('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
    await _loadFont('Barlow Condensed', [
      'assets/fonts/BarlowCondensed-SemiBold.ttf',
      'assets/fonts/BarlowCondensed-Bold.ttf',
    ]);
    Directory(_output).createSync(recursive: true);
  });

  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name} screens', (tester) async {
      final database = createTestDatabase();
      addTearDown(database.close);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.runAsync(() => _addSampleData(database));
      await pumpApp(
        tester,
        FakeAuthRepository(currentUser: testUser),
        database: database,
      );
      tester.view
        ..devicePixelRatio = _pixelRatio
        ..physicalSize = _screen * _pixelRatio
        ..padding = const FakeViewPadding(top: _statusBar * _pixelRatio);
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.tap(finder.first);
        await tester.pumpAndSettle();
      }

      Future<void> goBack() => tap(find.byType(BackButton).hitTestable());

      Future<void> capture(String name) async {
        await _loadImages(tester);
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        _screens[(name, brightness)] = (await tester.runAsync(
          () => layer.toImage(Offset.zero & _screen * _pixelRatio),
        ))!;
      }

      await capture('today');
      await tap(tabNamed('Calendario'));
      await capture('calendar');
      await tap(tabNamed('Progreso'));
      await capture('weight');
      await tap(find.text('Entrenos'));
      await capture('training');
      await tap(find.text('Fotos'));
      await tap(find.text('Tomar fotos'));
      await capture('photos');
      await goBack();
      await tap(tabNamed('Ejercicios'));
      await tap(find.text('Curl de bíceps'));
      await capture('exercise');
      await goBack();
      await tap(tabNamed('Hoy'));
      await tap(find.text('Empezar'));
      await tap(find.text('Calentamiento'));
      await capture('warm-up');
      await goBack();
      await tap(find.byTooltip('Más peso: Press de banca'));
      await tap(find.byTooltip('Marcar Sentadilla'));
      await capture('workout');
    });
  }

  testWidgets('images', (tester) async {
    for (final MapEntry(key: name, value: brightness) in _screenshots.entries) {
      await _save(
        tester,
        name,
        _Phone(_screens[(name, brightness)]!, width: 300),
      );
    }
    await _save(tester, 'banner', const _Banner());
    for (final MapEntry(key: name, value: badge) in _badges.entries) {
      await _save(tester, 'badge-$name', badge);
    }
  });
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(file).readAsBytesSync())),
    );
  }
  await loader.load();
}

/// Images load outside the simulated clock.
Future<void> _loadImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> _addSampleData(AppDatabase database) async {
  final today = DateTime.now().dateOnly;
  final routines = testPlans[1].routines;
  await RoutineRepository(database).save(routines);
  await PlanRepository(database, userId: testUser.id).save({
    today: routines[0].id,
    today.plusDays(2): routines[1].id,
    today.plusDays(4): routines[2].id,
  });

  for (final (daysAgo, routine, kg) in [
    (21, routines[0], 7.0),
    (18, routines[1], 8.0),
    (14, routines[0], 10.0),
    (11, routines[2], 12.0),
    (7, routines[0], 10.0),
    (3, routines[2], 12.0),
  ]) {
    final day = DateTime.now().subtract(Duration(days: daysAgo));
    final workouts = WorkoutRepository(database, now: () => day);
    final id = await workouts.start(routineId: routine.id);
    for (final exercise in routine.exercises) {
      await workouts.saveSets(id, exercise.exerciseId, [
        for (var number = 1; number <= exercise.sets; number++)
          WorkoutSet(
            exerciseId: exercise.exerciseId,
            number: number,
            reps: exercise.reps,
            weightKg: exercise.exerciseId == 'Plank' ? 0 : kg,
          ),
      ]);
    }
    await workouts.finish((await workouts.watch(id).first)!);
  }

  final weights = BodyWeightRepository(database, userId: testUser.id);
  for (final (daysAgo, kg) in [
    (35, 74.2),
    (28, 73.8),
    (21, 73.9),
    (14, 73.1),
    (7, 72.8),
    (1, 72.4),
  ]) {
    await weights.save(BodyWeight(day: today.plusDays(-daysAgo), kg: kg));
  }
}

/// Twice as large as it is shown, to look sharp on any screen.
Future<void> _save(WidgetTester tester, String name, Widget child) async {
  final key = GlobalKey();
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size.square(1200);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: key, child: child),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// One screen inside a simple phone.
class _Phone extends StatelessWidget {
  const _Phone(this.screen, {required this.width});

  static const _bezelRatio = 0.03;

  static Size sizeFor(double width) {
    final bezel = width * _bezelRatio;
    final screenWidth = width - bezel * 2;
    return Size(
      width,
      screenWidth * _screen.height / _screen.width + bezel * 2,
    );
  }

  final ui.Image screen;
  final double width;

  @override
  Widget build(BuildContext context) {
    final size = sizeFor(width);
    final bezel = width * _bezelRatio;
    final radius = width * 0.12;
    return Container(
      width: size.width,
      height: size.height,
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: AppColors.darkRaised,
        border: Border.all(color: AppColors.darkLine, width: width * 0.005),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - bezel),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RawImage(
              image: screen,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                width: width * 0.035,
                height: width * 0.035,
                margin: EdgeInsets.only(top: width * 0.025),
                decoration: const BoxDecoration(
                  color: AppColors.darkRaised,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 1000,
        height: 420,
        color: AppColors.black,
        child: Stack(
          children: [
            const Positioned(
              left: 64,
              top: 0,
              bottom: 0,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppLogo(size: 84),
                  SizedBox(height: 20),
                  Text(
                    'Gymora',
                    style: TextStyle(
                      fontFamily: 'Barlow Condensed',
                      fontWeight: FontWeight.w700,
                      fontSize: 92,
                      height: 1,
                      color: AppColors.white,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Organiza tu gym.\nMira cómo avanzas.',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 24,
                      height: 1.35,
                      color: AppColors.darkMuted,
                    ),
                  ),
                ],
              ),
            ),
            for (final (left, top, name, brightness) in [
              (368.0, 96.0, 'today', Brightness.light),
              (776.0, 96.0, 'weight', Brightness.light),
              (572.0, 40.0, 'workout', Brightness.dark),
            ])
              Positioned(
                left: left,
                top: top,
                child: _Phone(_screens[(name, brightness)]!, width: 192),
              ),
          ],
        ),
      ),
    );
  }
}

/// A name and its value.
class _Badge extends StatelessWidget {
  const _Badge(this.name, this.value, {this.color = AppColors.berry});

  final String name;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _part(name, AppColors.lightMuted, AppColors.white),
        _part(
          value,
          color,
          color == AppColors.yellow ? AppColors.ink : AppColors.white,
        ),
      ],
    ),
  );

  Widget _part(String text, Color background, Color foreground) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 9),
    color: background,
    alignment: Alignment.center,
    child: Text(
      text,
      style: TextStyle(
        fontFamily: 'Roboto',
        fontWeight: FontWeight.w500,
        fontSize: 13,
        color: foreground,
      ),
    ),
  );
}
