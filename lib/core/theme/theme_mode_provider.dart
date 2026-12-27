import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings/setting_notifier.dart';

/// Light, dark or the one of the phone.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends SettingNotifier<ThemeMode> {
  @override
  String get name => 'theme';

  @override
  ThemeMode get initial => ThemeMode.system;

  @override
  Map<String, Object?> encode(ThemeMode value) => {'mode': value.name};

  @override
  ThemeMode decode(Map<String, Object?> json) =>
      ThemeMode.values.byName(json['mode']! as String);
}
