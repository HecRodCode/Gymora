import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../domain/progress_photo.dart';
import 'photo_frame.dart';
import 'pose_outlines.dart';

/// Goes over the camera to stand always in the same place: the last photo, or an
/// outline when there is none.
class PoseGuide extends StatelessWidget {
  const PoseGuide({
    super.key,
    required this.pose,
    required this.previous,
    required this.isMirrored,
  });

  final PhotoPose pose;
  final File? previous;

  /// Like the camera that is behind.
  final bool isMirrored;

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: isMirrored,
    child: switch (previous) {
      final previous? => Opacity(opacity: 0.35, child: Picture(previous)),
      null => CustomPaint(
        painter: _OutlinePainter(
          pose == PhotoPose.side ? sideOutline : frontOutline,
        ),
      ),
    },
  );
}

class _OutlinePainter extends CustomPainter {
  const _OutlinePainter(this.points);

  /// The x and y of each one.
  final List<int> points;

  @override
  void paint(Canvas canvas, Size size) {
    final body = _outline(size);
    canvas
      // The body stands out because the rest is darker.
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addPath(body, Offset.zero),
        Paint()..color = Colors.black.withValues(alpha: 0.4),
      )
      ..drawPath(
        body,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round,
      );
  }

  /// Curves from the middle of two points to the middle of the next two.
  Path _outline(Size size) {
    final scale = size.height / outlineHeight;
    final left = (size.width - outlineWidth * scale) / 2;
    final count = points.length ~/ 2;
    Offset point(int index) {
      final at = index % count * 2;
      return Offset(left + points[at] * scale, points[at + 1] * scale);
    }

    final path = Path();
    for (var index = 0; index <= count; index++) {
      final middle = (point(index) + point(index + 1)) / 2;
      if (index == 0) {
        path.moveTo(middle.dx, middle.dy);
      } else {
        final Offset(:dx, :dy) = point(index);
        path.quadraticBezierTo(dx, dy, middle.dx, middle.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) =>
      points != oldDelegate.points;
}
