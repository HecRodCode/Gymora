import '../../../core/day.dart';

/// In the order that they are taken.
enum PhotoPose { front, side, back }

class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.pose,
    required this.takenAt,
  });

  final String id;
  final PhotoPose pose;

  /// On the clock of the phone.
  final DateTime takenAt;

  DateTime get day => takenAt.dateOnly;
}

/// The photos of a month, one for each pose at most.
class PhotoMonth {
  const PhotoMonth(this.month, this.photos);

  /// Its first day.
  final DateTime month;
  final Map<PhotoPose, ProgressPhoto> photos;

  List<PhotoPose> get missing => [
    for (final pose in PhotoPose.values)
      if (!photos.containsKey(pose)) pose,
  ];
}

/// Newest first, like [photos].
List<PhotoMonth> photoMonths(Iterable<ProgressPhoto> photos) {
  final months = <DateTime, Map<PhotoPose, ProgressPhoto>>{};
  for (final photo in photos) {
    (months[photo.day.startOfMonth] ??= {}).putIfAbsent(
      photo.pose,
      () => photo,
    );
  }
  return [
    for (final MapEntry(key: month, value: photos) in months.entries)
      PhotoMonth(month, photos),
  ];
}

/// The same day of the following month, or its last one if it is shorter.
DateTime nextPhotoDay(DateTime last) {
  final sameDay = DateTime(last.year, last.month + 1, last.day);
  return sameDay.day == last.day
      ? sameDay
      : DateTime(last.year, last.month + 2, 0);
}
