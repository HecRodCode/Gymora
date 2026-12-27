import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/day.dart';
import '../../../core/files/photo_files_provider.dart';
import '../../../core/settings/setting_notifier.dart';
import '../../calendar/presentation/plan_providers.dart';
import '../../exercises/presentation/exercise_providers.dart';
import '../../photos/presentation/photo_providers.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../routines/presentation/routine_providers.dart';
import '../../workouts/presentation/workout_providers.dart';
import '../data/local_notifications.dart';
import '../data/phone_notifications.dart';
import '../domain/plan_reminders.dart';
import '../domain/reminder.dart';
import '../domain/reminder_settings.dart';
import 'reminder_text.dart';

final phoneNotificationsProvider = Provider<PhoneNotifications>(
  (ref) => LocalNotifications(ref.watch(storageProvider)),
);

final reminderSettingsProvider =
    NotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
    );

class ReminderSettingsNotifier extends SettingNotifier<ReminderSettings> {
  @override
  String get name => 'reminders';

  @override
  ReminderSettings get initial => const ReminderSettings();

  @override
  Map<String, Object?> encode(ReminderSettings value) => value.toJson();

  @override
  ReminderSettings decode(Map<String, Object?> json) =>
      ReminderSettings.fromJson(json);

  // Each phone needs its own permission, so a new one asks again.
  @override
  Map<String, Object?> toAccount(ReminderSettings value) =>
      value.toJson()..remove(_isOn);

  @override
  ReminderSettings fromAccount(
    Map<String, Object?> json,
    ReminderSettings current,
  ) => decode({...json, _isOn: current.isOn});

  static const _isOn = 'isOn';

  void turn(ReminderKind kind, {required bool isOn}) => save(
    state.copyWith(
      off: isOn ? ({...state.off}..remove(kind)) : {...state.off, kind},
    ),
  );
}

/// Whether Android lets the reminders appear.
final remindersAllowedProvider =
    AsyncNotifierProvider<RemindersAllowedNotifier, bool>(
      RemindersAllowedNotifier.new,
    );

class RemindersAllowedNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    // It may have changed in the settings.
    final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(lifecycle.dispose);
    return ref.watch(phoneNotificationsProvider).areAllowed();
  }

  Future<bool> request() async {
    final isAllowed = await ref
        .read(phoneNotificationsProvider)
        .requestPermission();
    if (ref.mounted) state = AsyncData(isAllowed);
    return isAllowed;
  }
}

/// Keeps the reminders of the phone equal to what is planned and done.
final reminderSchedulerProvider = Provider<void>((ref) {
  final scheduler = ref.watch(_schedulerProvider);
  // Another day may have started.
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);

  final settings = ref.watch(reminderSettingsProvider);
  final isSignedIn = ref.watch(databaseProvider) != null;
  if (!isSignedIn || settings.isOn != true) return scheduler.apply(const []);

  final now = DateTime.now();
  final days = (from: now.dateOnly, to: now.dateOnly.plusDays(plannedDays));
  final values = (
    ref.watch(exerciseCatalogProvider).value,
    ref.watch(routinesProvider).value,
    ref.watch(plannedProvider(days)).value,
    ref.watch(latestWorkoutsProvider).value,
    ref.watch(bodyWeightsProvider).value,
    ref.watch(photoMonthsProvider).value,
  );
  if (values case (
    final catalog?,
    final routines?,
    final planned?,
    final workouts?,
    final weights?,
    final photoMonths?,
  )) {
    // Several of them change at once.
    final timer = Timer(
      _delayAfterChange,
      () => scheduler.apply([
        for (final reminder in planReminders(
          now: now,
          settings: settings,
          routines: routines,
          planned: planned,
          workouts: workouts,
          weights: weights,
          photoMonths: photoMonths,
        ))
          reminder.toNotification(catalog),
      ]),
    );
    ref.onDispose(timer.cancel);
  }
});

const _delayAfterChange = Duration(milliseconds: 300);

final _schedulerProvider = Provider(
  (ref) => _Scheduler(ref.watch(phoneNotificationsProvider)),
);

/// Sends the reminders to the phone one list after another.
class _Scheduler {
  _Scheduler(this._notifications);

  final PhoneNotifications _notifications;
  List<PhoneNotification>? _applied;
  Future<void> _working = Future.value();

  void apply(List<PhoneNotification> notifications) {
    if (listEquals(notifications, _applied)) return;
    _applied = notifications;
    _working = _working.then((_) async {
      // A newer list came in the meantime.
      if (_applied != notifications) return;
      try {
        await _notifications.replaceAll(notifications);
      } on Object catch (error) {
        debugPrint('The reminders were not scheduled: $error');
        if (_applied == notifications) _applied = null;
      }
    });
  }
}
