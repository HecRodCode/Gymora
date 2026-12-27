import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/theme/app_colors.dart';
import 'phone_notifications.dart';

/// Schedules the notifications on Android, without a server.
class LocalNotifications implements PhoneNotifications {
  LocalNotifications(this._storage);

  static const _icon = 'ic_notification';
  static const _channelId = 'reminders';
  static const _channelName = 'Avisos';

  /// Private folder, where Android finds the pictures.
  final Directory _storage;
  final _plugin = FlutterLocalNotificationsPlugin();
  final _opened = StreamController<String>();
  final _pictures = <String, Future<String>>{};
  late final Future<void> _ready = _start();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  Stream<String> get opened {
    unawaited(_ready.catchError((_) {}));
    return _opened.stream;
  }

  Future<void> _start() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
      onDidReceiveNotificationResponse: _open,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      _open(launch.notificationResponse);
    }
  }

  void _open(NotificationResponse? response) {
    if (response?.payload case final location?) _opened.add(location);
  }

  @override
  Future<bool> areAllowed() async {
    await _ready;
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> requestPermission() async {
    await _ready;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> openSettings() async {
    await _ready;
    await _android?.openAppNotificationSettings();
  }

  @override
  Future<void> replaceAll(List<PhoneNotification> notifications) async {
    await _ready;
    final ids = {for (final notification in notifications) notification.id};
    for (final shown in await _plugin.getActiveNotifications()) {
      if (shown.id case final id? when !ids.contains(id)) {
        await _plugin.cancel(id: id);
      }
    }
    await _plugin.cancelAllPendingNotifications();
    // Android may show the others an hour late. Only Android 12 lets the user
    // take this permission away.
    final isExact = await _android?.canScheduleExactNotifications() ?? false;
    final mode = isExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final notification in notifications) {
      if (notification.at.isAfter(DateTime.now())) {
        await _schedule(notification, mode);
      }
    }
  }

  Future<void> _schedule(
    PhoneNotification notification,
    AndroidScheduleMode mode,
  ) async {
    final picture = notification.picture;
    final file = picture == null
        ? null
        : await (_pictures[picture] ??= _export(picture));
    await _plugin.zonedSchedule(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      payload: notification.location,
      // It happens once, so its instant is enough and the zone is not needed.
      scheduledDate: tz.TZDateTime.from(notification.at, tz.UTC),
      androidScheduleMode: mode,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          color: AppColors.berry,
          largeIcon: file == null ? null : FilePathAndroidBitmap(file),
          styleInformation: BigTextStyleInformation(notification.body),
        ),
      ),
    );
  }

  /// Copies a picture of the app to a file.
  Future<String> _export(String asset) async {
    final data = await rootBundle.load(asset);
    final file = File('${_storage.path}/reminders/${asset.split('/').last}');
    await file.create(recursive: true);
    await file.writeAsBytes(Uint8List.sublistView(data));
    return file.path;
  }
}
