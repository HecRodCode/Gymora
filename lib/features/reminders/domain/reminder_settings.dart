import 'package:flutter/foundation.dart';

import 'reminder.dart';

/// What the user wants to be reminded of on this phone. Times are minutes since
/// midnight.
@immutable
class ReminderSettings {
  const ReminderSettings({
    this.isOn,
    this.off = const {},
    this.gymMinute = 7 * 60,
    this.weightWeekday = DateTime.saturday,
    this.weightMinute = 8 * 60,
    this.photosMinute,
    this.weekMinute = 18 * 60,
  });

  factory ReminderSettings.fromJson(Map<String, Object?> json) {
    const initial = ReminderSettings();
    return ReminderSettings(
      isOn: json['isOn'] as bool?,
      off: {
        for (final name in json['off'] as List? ?? const [])
          ?ReminderKind.values.asNameMap()[name],
      },
      gymMinute: json['gymMinute'] as int? ?? initial.gymMinute,
      weightWeekday: json['weightWeekday'] as int? ?? initial.weightWeekday,
      weightMinute: json['weightMinute'] as int? ?? initial.weightMinute,
      photosMinute: json['photosMinute'] as int?,
      weekMinute: json['weekMinute'] as int? ?? initial.weekMinute,
    );
  }

  /// Null until the user is asked.
  final bool? isOn;

  /// The ones that are not wanted.
  final Set<ReminderKind> off;

  /// When the user usually gets to the gym.
  final int gymMinute;
  final int weightWeekday;
  final int weightMinute;

  /// Null for the time of the last ones, to have the same light.
  final int? photosMinute;
  final int weekMinute;

  bool wants(ReminderKind kind) => (isOn ?? false) && !off.contains(kind);

  ReminderSettings copyWith({
    bool? isOn,
    Set<ReminderKind>? off,
    int? gymMinute,
    int? weightWeekday,
    int? weightMinute,
    int? Function()? photosMinute,
    int? weekMinute,
  }) => ReminderSettings(
    isOn: isOn ?? this.isOn,
    off: off ?? this.off,
    gymMinute: gymMinute ?? this.gymMinute,
    weightWeekday: weightWeekday ?? this.weightWeekday,
    weightMinute: weightMinute ?? this.weightMinute,
    photosMinute: photosMinute == null ? this.photosMinute : photosMinute(),
    weekMinute: weekMinute ?? this.weekMinute,
  );

  Map<String, Object?> toJson() => {
    'isOn': isOn,
    'off': [for (final kind in off) kind.name],
    'gymMinute': gymMinute,
    'weightWeekday': weightWeekday,
    'weightMinute': weightMinute,
    'photosMinute': photosMinute,
    'weekMinute': weekMinute,
  };
}
