import 'package:intl/intl.dart';

import '../../../core/day.dart';
import '../domain/progress_photo.dart';

final _dayAndMonth = DateFormat.MMMMd('es');
final _fullDay = DateFormat.yMMMMd('es');
final _shortMonth = DateFormat('MMM y', 'es');

extension PhotoPoseText on PhotoPose {
  /// For a tile.
  String get label => switch (this) {
    PhotoPose.front => 'Frente',
    PhotoPose.side => 'Lado',
    PhotoPose.back => 'Espalda',
  };

  String get title => switch (this) {
    PhotoPose.front => 'De frente',
    PhotoPose.side => 'De lado',
    PhotoPose.back => 'De espalda',
  };

  /// How to stand.
  String get hint => switch (this) {
    PhotoPose.front => 'Mira al teléfono',
    PhotoPose.side => 'Gira a tu izquierda',
    PhotoPose.back => 'Mira al otro lado',
  };

  String get figure => 'assets/poses/$name.webp';
}

/// Such as "27 de diciembre".
String photoDay(DateTime day) => _dayAndMonth.format(day);

/// Such as "27 de diciembre de 2026".
String photoFullDay(DateTime day) => _fullDay.format(day);

/// Such as "Dic 2026".
String photoMonth(DateTime day) =>
    toBeginningOfSentenceCase(_shortMonth.format(day), 'es');

/// Such as "27 de diciembre" or "Del 27 al 29 de diciembre".
String photoDays(Iterable<ProgressPhoto> photos) {
  final days = [for (final photo in photos) photo.day]..sort();
  final (first, last) = (days.first, days.last);
  return first.daysUntil(last) == 0
      ? photoDay(first)
      : 'Del ${first.day} al ${photoDay(last)}';
}
