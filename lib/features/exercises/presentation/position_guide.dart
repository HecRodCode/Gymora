import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/position_cue.dart';
import 'exercise_illustration.dart';

/// Shows how to stand, sit or hold the weight with close-ups of the picture.
class PositionGuide extends StatelessWidget {
  const PositionGuide(this.cues, {super.key});

  static const _gap = 16.0;

  final List<PositionCue> cues;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // One column when the text is too large for two.
      final wanted = MediaQuery.textScalerOf(context).scale(140);
      final columns = (constraints.maxWidth / wanted).floor().clamp(1, 2);
      final width = (constraints.maxWidth - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: 20,
        children: [
          for (final (index, cue) in cues.indexed)
            SizedBox(
              width: width,
              child: _CueCard(cue, number: index + 1),
            ),
        ],
      );
    },
  );
}

class _CueCard extends StatelessWidget {
  const _CueCard(this.cue, {required this.number});

  final PositionCue cue;
  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(aspectRatio: 1, child: _CloseUp(cue)),
          ),
          const SizedBox(height: 10),
          Text(
            '$number. ${cue.title}',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            cue.text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseUp extends StatelessWidget {
  const _CloseUp(this.cue);

  /// Smallest part of the picture that is shown, to recognize the body.
  static const _minSide = 0.42;
  static const _margin = 0.1;

  final PositionCue cue;

  /// The square around the points, without leaving the picture.
  Rect get _view {
    var bounds = Rect.fromPoints(cue.points.first, cue.points.first);
    for (final point in cue.points) {
      bounds = bounds.expandToInclude(Rect.fromPoints(point, point));
    }
    final side = (bounds.longestSide + _margin * 2).clamp(_minSide, 1.0);
    return Rect.fromLTWH(
      (bounds.center.dx - side / 2).clamp(0, 1 - side),
      (bounds.center.dy - side / 2).clamp(0, 1 - side),
      side,
      side,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final view = _view;
      final scale = constraints.maxWidth / view.width;
      return Stack(
        children: [
          Positioned(
            left: -view.left * scale,
            top: -view.top * scale,
            width: scale,
            height: scale,
            child: CustomPaint(
              foregroundPainter: _MarkPainter(cue),
              child: ExerciseIllustration(path: cue.picture),
            ),
          ),
        ],
      );
    },
  );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.cue);

  final PositionCue cue;

  @override
  void paint(Canvas canvas, Size size) {
    final points = [
      for (final point in cue.points) point.scale(size.width, size.height),
    ];
    final path = Path();
    switch (cue.mark) {
      case CueMark.ring:
        path.addOval(Rect.fromCircle(center: points.single, radius: 30));
      case CueMark.line || CueMark.angle:
        path.addPolygon(points, false);
      case CueMark.arrow:
        path.addPolygon(points, false);
        final [from, to] = points;
        final direction = (from - to).direction;
        path.addPolygon([
          to + Offset.fromDirection(direction - math.pi / 4.5, 15),
          to,
          to + Offset.fromDirection(direction + math.pi / 4.5, 15),
        ], false);
    }

    // A dark edge keeps the mark visible over the white figure.
    for (final (color, width) in const [
      (AppColors.stage, 8.0),
      (AppColors.berryVivid, 4.5),
    ]) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (cue.mark case CueMark.line || CueMark.angle) {
      for (final point in points) {
        canvas
          ..drawCircle(point, 7.5, Paint()..color = AppColors.stage)
          ..drawCircle(point, 5.5, Paint()..color = AppColors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.cue != cue;
}
