import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymora/features/reminders/data/local_notifications.dart';

const _channel = MethodChannel('dexterous.com/flutter/local_notifications');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The mode in which a reminder is scheduled.
  Future<Object?> modeWhen({required bool canBeExact}) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();

    final scheduled = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'zonedSchedule') {
        scheduled.add(call.arguments as Map<Object?, Object?>);
      }
      return switch (call.method) {
        'initialize' => true,
        'canScheduleExactNotifications' => canBeExact,
        'getActiveNotifications' => <Object?>[],
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));

    await LocalNotifications(Directory.systemTemp).replaceAll([
      (
        id: 1,
        at: DateTime.now().add(const Duration(hours: 1)),
        title: 'Hoy toca pesarte',
        body: 'En ayunas y con la misma báscula.',
        location: '/',
        picture: null,
      ),
    ]);
    final details = scheduled.single['platformSpecifics'];
    return (details! as Map<Object?, Object?>)['scheduleMode'];
  }

  test('the reminders come on time', () async {
    expect(await modeWhen(canBeExact: true), 'exactAllowWhileIdle');
  });

  test('they still come when Android does not let them be exact', () async {
    expect(await modeWhen(canBeExact: false), 'inexactAllowWhileIdle');
  });
}
