import 'dart:ui' show Offset;

/// How a cue is drawn over the picture.
enum CueMark {
  /// Circles one part of the body.
  ring,

  /// Parts of the body that stay aligned.
  line,

  /// The bend of a joint, which is the middle point.
  angle,

  /// Where a part of the body moves to.
  arrow,
}

/// One thing to check about the position, shown on the picture itself.
class PositionCue {
  const PositionCue({
    required this.title,
    required this.text,
    required this.picture,
    required this.mark,
    required this.points,
  });

  final String title;
  final String text;

  /// Asset path of the illustration.
  final String picture;
  final CueMark mark;

  /// From (0, 0) to (1, 1) on the picture.
  final List<Offset> points;
}
