import 'package:gymora/core/device.dart';

class FakeDevice implements Device {
  /// Such as `..-`: short, short and long.
  String beeps = '';
  bool isScreenOn = false;
  bool openedSettings = false;

  @override
  Future<void> beep({bool isLong = false}) async => beeps += isLong ? '-' : '.';

  @override
  Future<void> keepScreenOn(bool isOn) async => isScreenOn = isOn;

  @override
  Future<void> openSettings() async => openedSettings = true;
}
