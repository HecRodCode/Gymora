import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final deviceProvider = Provider<Device>((ref) => const Device());

/// What the app asks Android for directly, in `MainActivity.kt`.
class Device {
  const Device();

  static const _channel = MethodChannel('gymora/device');

  Future<void> beep({bool isLong = false}) =>
      _channel.invokeMethod('beep', isLong);

  Future<void> keepScreenOn(bool isOn) =>
      _channel.invokeMethod('keepScreenOn', isOn);

  /// The page of this app in the settings, to change its permissions.
  Future<void> openSettings() => _channel.invokeMethod('openSettings');
}
