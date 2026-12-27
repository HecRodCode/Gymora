import 'package:intl/intl.dart';

import '../../../core/router/app_routes.dart';
import '../../exercises/domain/exercise_catalog.dart';
import '../../routines/domain/routine_muscles.dart';
import '../../routines/presentation/routine_text.dart';
import '../data/phone_notifications.dart';
import '../domain/reminder.dart';

final _month = DateFormat.MMMM('es');

extension ReminderText on Reminder {
  /// The same for a kind and day, to replace or remove it later.
  int get _id =>
      DateTime.utc(at.year, at.month, at.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay *
          ReminderKind.values.length +
      kind.index;

  String get _routine => routine?.name ?? 'entrenar';

  String get _title => switch (kind) {
    ReminderKind.gym => 'Hoy toca $_routine',
    ReminderKind.unrecorded => '¿Entrenaste hoy?',
    ReminderKind.weight => 'Hoy toca pesarte',
    ReminderKind.photos => 'Hoy tocan tus fotos del mes',
    ReminderKind.missingPhotos => 'Te faltan las fotos de ${_month.format(at)}',
    ReminderKind.emptyWeek => 'No tienes planeada la semana',
  };

  // Neither the weight nor the photos appear: it is read on the lock screen.
  String get _body => switch (kind) {
    ReminderKind.gym => switch (routine?.exercises.length ?? 0) {
      1 => '1 ejercicio. Míralo antes de ir.',
      final count => '${exerciseCount(count)}. Míralos antes de ir.',
    },
    ReminderKind.unrecorded => 'Te tocaba $_routine. Márcalo con un toque.',
    ReminderKind.weight => 'En ayunas y con la misma báscula.',
    ReminderKind.photos => 'Frente, lado y espalda.',
    ReminderKind.missingPhotos => 'Aún puedes tomarlas hoy.',
    ReminderKind.emptyWeek => 'Elige qué rutina haces cada día.',
  };

  String get _location => switch (kind) {
    ReminderKind.gym => switch (routine) {
      final routine? => AppRoutes.routineFor(AppRoutes.today, routine.id),
      null => AppRoutes.today,
    },
    ReminderKind.unrecorded => AppRoutes.today,
    ReminderKind.weight => AppRoutes.recordWeight,
    ReminderKind.photos || ReminderKind.missingPhotos => AppRoutes.takePhotos,
    ReminderKind.emptyWeek => AppRoutes.weekPlan,
  };

  PhoneNotification toNotification(ExerciseCatalog catalog) => (
    id: _id,
    at: at,
    title: _title,
    body: _body,
    location: _location,
    picture: switch ((kind, routine)) {
      (ReminderKind.gym, final routine?) => mainMuscles(
        routine,
        catalog,
      ).firstOrNull?.picture,
      _ => null,
    },
  );
}
