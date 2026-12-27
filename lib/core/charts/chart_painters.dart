import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The selected value stands out and the others stay in gray.
class ChartColors {
  const ChartColors({
    required this.selected,
    required this.rest,
    required this.grid,
    required this.surface,
    required this.text,
    required this.mutedText,
  });

  factory ChartColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return ChartColors(
      selected: isDark ? AppColors.yellow : AppColors.berry,
      rest: isDark ? AppColors.darkChart : AppColors.lightChart,
      grid: colors.outlineVariant,
      surface: colors.surfaceContainer,
      text: colors.onSurface,
      mutedText: colors.onSurfaceVariant,
    );
  }

  final Color selected;
  final Color rest;
  final Color grid;

  /// The card behind the chart.
  final Color surface;
  final Color text;
  final Color mutedText;
}

TextPainter _textPainter(
  String text,
  Color color,
  TextStyle style,
  TextScaler scaler, {
  FontWeight? weight,
}) => TextPainter(
  text: TextSpan(
    text: text,
    style: style.copyWith(color: color, fontWeight: weight),
  ),
  textDirection: TextDirection.ltr,
  textScaler: scaler,
)..layout();

/// Columns from zero. Each one shows its mark when all of them fit, or else
/// only the selected one does.
class BarPainter extends CustomPainter {
  const BarPainter({
    required this.values,
    required this.marks,
    required this.selected,
    required this.colors,
    required this.style,
    required this.scaler,
    this.minTop = 0,
  });

  static const _maxThickness = 24.0;
  static const _markGap = 4.0;

  final List<double> values;

  /// Short texts for the top of each column, or none.
  final List<String> marks;
  final int selected;
  final ChartColors colors;
  final TextStyle style;
  final TextScaler scaler;

  /// The scale reaches at least this value.
  final double minTop;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / values.length;
    final thickness = math.min(slot * 0.6, _maxThickness);
    final painters = [
      for (final (index, mark) in marks.indexed)
        _textPainter(
          mark,
          index == selected ? colors.text : colors.mutedText,
          style,
          scaler,
          weight: index == selected ? FontWeight.w700 : null,
        ),
    ];
    final allFit = painters.every((mark) => mark.width + _markGap <= slot);
    final marksHeight = painters.isEmpty
        ? 0.0
        : painters.first.height + _markGap;
    final height = size.height - marksHeight;
    final top = math.max(values.reduce(math.max), minTop);

    for (final (index, value) in values.indexed) {
      final center = slot * (index + 0.5);
      final length = top == 0 ? 0.0 : height * value / top;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(
            center - thickness / 2,
            size.height - length,
            center + thickness / 2,
            size.height,
          ),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        Paint()..color = index == selected ? colors.selected : colors.rest,
      );
      if (painters.isEmpty || !(allFit || index == selected)) continue;
      final mark = painters[index];
      final left = (center - mark.width / 2).clamp(
        0.0,
        math.max<double>(size.width - mark.width, 0),
      );
      mark.paint(
        canvas,
        Offset(left, size.height - length - _markGap - mark.height),
      );
    }
    for (final mark in painters) {
      mark.dispose();
    }
    if (marks.isEmpty) return;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = colors.grid,
    );
  }

  @override
  bool shouldRepaint(BarPainter old) => true;
}

/// Where the points of a line go. The scale does not start at zero, so it says
/// its values at the side.
class LineLayout {
  LineLayout({
    required this.size,
    required this.values,
    required this.positions,
    required TextStyle style,
    required TextScaler scaler,
    required ChartColors colors,
    required String Function(double value) markOf,
  }) {
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    // Small changes should not look like big ones.
    final margin = math.max(_minSpan - (high - low), 0) / 2;
    final step = _steps.firstWhere(
      (step) => (high - low + 2 * margin) / step <= _maxSteps,
      orElse: () => _steps.last,
    );
    final first = ((low - margin) / step).floor();
    final last = ((high + margin) / step).ceil();
    ticks = [
      for (var i = first; i <= last; i++)
        (
          value: i * step,
          mark: _textPainter(markOf(i * step), colors.mutedText, style, scaler),
        ),
    ];
    _left = ticks.map((tick) => tick.mark.width).reduce(math.max) + 12;
    _inset = math.max(ticks.first.mark.height / 2, dotRadius + 2);
  }

  static const _minSpan = 2.0;
  static const _maxSteps = 3;
  static const _steps = [0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0];
  static const dotRadius = 5.0;

  final Size size;
  final List<double> values;

  /// From 0 to 1, in order.
  final List<double> positions;
  late final List<({double value, TextPainter mark})> ticks;
  late final double _left;
  late final double _inset;

  double get left => _left;
  double get top => _inset;
  double get bottom => size.height - _inset;

  double yOf(double value) {
    final low = ticks.first.value;
    final span = ticks.last.value - low;
    return bottom - (bottom - top) * (value - low) / span;
  }

  Offset pointAt(int index) {
    final start = _left + dotRadius;
    final width = size.width - start - dotRadius - 2;
    return Offset(start + width * positions[index], yOf(values[index]));
  }

  int nearest(double x) {
    var best = 0;
    for (var i = 1; i < values.length; i++) {
      final isCloser = (pointAt(i).dx - x).abs() < (pointAt(best).dx - x).abs();
      if (isCloser) best = i;
    }
    return best;
  }
}

class LinePainter extends CustomPainter {
  const LinePainter({
    required this.layout,
    required this.selected,
    required this.colors,
  });

  /// With more points than this they would touch each other.
  static const _maxDots = 14;

  final LineLayout layout;
  final int selected;
  final ChartColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = colors.grid;
    for (final (:value, :mark) in layout.ticks) {
      final y = layout.yOf(value);
      canvas.drawLine(Offset(layout.left, y), Offset(size.width, y), grid);
      mark.paint(canvas, Offset(0, y - mark.height / 2));
    }

    final points = [
      for (var i = 0; i < layout.values.length; i++) layout.pointAt(i),
    ];
    final x = points[selected].dx;
    canvas
      ..drawLine(
        Offset(x, layout.top),
        Offset(x, layout.bottom),
        Paint()..color = colors.rest,
      )
      ..drawPoints(
        ui.PointMode.polygon,
        points,
        Paint()
          ..color = colors.selected
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    for (final (index, point) in points.indexed) {
      final isSelected = index == selected;
      if (!isSelected && points.length > _maxDots) continue;
      final radius = isSelected ? LineLayout.dotRadius + 1 : 4.0;
      canvas
        ..drawCircle(point, radius + 2, Paint()..color = colors.surface)
        ..drawCircle(point, radius, Paint()..color = colors.selected);
    }
  }

  @override
  bool shouldRepaint(LinePainter old) => true;
}
