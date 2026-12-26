import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The Gymora mark: a blackberry, "mora" in Spanish.
///
/// The Android launcher icon in `res/drawable/ic_launcher_foreground.xml`
/// repeats these shapes, so change both together.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.berry,
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: const CustomPaint(painter: _LogoPainter()),
    );
  }
}

/// Draws the berry around the origin, in a square of [_canvasSize] units.
class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  static const _canvasSize = 160.0;

  /// Vertical position and number of drupelets of each row.
  static const _rows = [(-16.4, 3), (2.0, 4), (20.4, 3), (38.8, 2)];
  static const _drupeletRadius = 10.4;
  static const _drupeletSpacing = 21.6;

  static const _crownY = -20.8;
  static const _leafAngles = [-80, -41, 0, 41, 80];
  static const _leafScale = 1.35;
  static final _leaf = Path()
    ..cubicTo(-7, -6, -6, -15, 0, -21)
    ..cubicTo(6, -15, 7, -6, 0, 0)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / _canvasSize);

    final leafPaint = Paint()..color = AppColors.yellow;
    for (final angle in _leafAngles) {
      canvas
        ..save()
        ..translate(0, _crownY)
        ..rotate(angle * math.pi / 180)
        ..scale(_leafScale)
        ..drawPath(_leaf, leafPaint)
        ..restore();
    }

    final drupeletPaint = Paint()..color = AppColors.white;
    for (final (y, count) in _rows) {
      for (var i = 0; i < count; i++) {
        final x = (i - (count - 1) / 2) * _drupeletSpacing;
        canvas.drawCircle(Offset(x, y), _drupeletRadius, drupeletPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => false;
}
