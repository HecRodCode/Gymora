import 'dart:async';

import 'package:gymora/features/reminders/data/phone_notifications.dart';

class FakePhoneNotifications implements PhoneNotifications {
  final _opened = StreamController<String>();

  bool isAllowed = false;

  /// What the user answers to Android.
  bool willAllow = true;
  bool openedSettings = false;
  List<PhoneNotification> scheduled = const [];

  List<String> get titles => [for (final one in scheduled) one.title];

  /// Touches one that is on the screen.
  void touch(String location) => _opened.add(location);

  @override
  Stream<String> get opened => _opened.stream;

  @override
  Future<bool> areAllowed() async => isAllowed;

  @override
  Future<bool> requestPermission() async => isAllowed = willAllow;

  @override
  Future<void> openSettings() async => openedSettings = true;

  @override
  Future<void> replaceAll(List<PhoneNotification> notifications) async =>
      scheduled = notifications;
}
