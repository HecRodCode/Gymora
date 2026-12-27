import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../weight_text.dart';
import 'chart_painters.dart';

/// A value of a chart and how to say it.
class ChartValue {
  const ChartValue({
    required this.value,
    required this.mark,
    required this.title,
    required this.caption,
  });

  final double value;

  /// Short, for the chart, such as "3".
  final String mark;

  /// Such as "3 días".
  final String title;

  /// When it was, such as "Esta semana".
  final String caption;
}

/// A chart that says the selected value above, which is the last one at first.
/// Touch or drag over it to see the others.
class ChartPanel extends StatefulWidget {
  /// Columns, to compare amounts.
  const ChartPanel.bars({
    super.key,
    required this.values,
    required this.start,
    required this.end,
    this.minTop = 0,
  }) : positions = null;

  /// A line, for something that changes little by little. The [positions] in
  /// time go from 0 to 1.
  const ChartPanel.line({
    super.key,
    required this.values,
    required List<double> this.positions,
    required this.start,
    required this.end,
  }) : minTop = 0;

  /// Oldest first. A single one is said without a chart.
  final List<ChartValue> values;
  final List<double>? positions;

  /// What the first and the last value are, for the ends of the chart.
  final String start;
  final String end;

  /// The columns are measured against at least this value.
  final double minTop;

  @override
  State<ChartPanel> createState() => _ChartPanelState();
}

class _ChartPanelState extends State<ChartPanel> {
  static const _height = 144.0;
  static const _maxSlot = 64.0;

  /// Null while it follows the last one.
  int? _selected;

  @override
  void didUpdateWidget(ChartPanel old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length) _selected = null;
  }

  void _select(int index) {
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final values = widget.values;
    final selected = _selected ?? values.length - 1;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(values[selected].title, style: theme.textTheme.headlineLarge),
        const SizedBox(height: 2),
        Text(values[selected].caption, style: muted),
        if (values.length > 1) ...[
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = widget.positions == null
                  ? math.min(constraints.maxWidth, values.length * _maxSlot)
                  : constraints.maxWidth;
              return SizedBox(
                width: width,
                child: Column(
                  children: [
                    Semantics(
                      label:
                          'Gráfica, de ${widget.start} a ${widget.end}: '
                          '${values.map((value) => value.mark).join('; ')}',
                      child: _chart(context, width, selected),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(child: Text(widget.start, style: muted)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.end,
                            textAlign: TextAlign.end,
                            style: muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _chart(BuildContext context, double width, int selected) {
    final colors = ChartColors.of(context);
    final style = Theme.of(context).textTheme.labelMedium!;
    final scaler = MediaQuery.textScalerOf(context);
    final values = [for (final value in widget.values) value.value];
    final size = Size(width, _height);

    final CustomPainter painter;
    final int Function(double x) indexAt;
    if (widget.positions case final positions?) {
      final layout = LineLayout(
        size: size,
        values: values,
        positions: positions,
        style: style,
        scaler: scaler,
        colors: colors,
        markOf: weightText,
      );
      painter = LinePainter(layout: layout, selected: selected, colors: colors);
      indexAt = layout.nearest;
    } else {
      painter = BarPainter(
        values: values,
        marks: [for (final value in widget.values) value.mark],
        selected: selected,
        colors: colors,
        style: style,
        scaler: scaler,
        minTop: widget.minTop,
      );
      indexAt = (x) =>
          (x * values.length / width).floor().clamp(0, values.length - 1);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The values are in the label.
      excludeFromSemantics: true,
      onTapDown: (details) => _select(indexAt(details.localPosition.dx)),
      onHorizontalDragUpdate: (details) =>
          _select(indexAt(details.localPosition.dx)),
      child: CustomPaint(size: size, painter: painter),
    );
  }
}

/// The shape of a [ChartPanel] of columns, to show at the side of its last
/// value.
class MiniBars extends StatelessWidget {
  const MiniBars(this.values, {super.key});

  static const _slot = 9.0;

  final List<double> values;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(values.length * _slot, 36),
    painter: BarPainter(
      values: values,
      marks: const [],
      selected: values.length - 1,
      colors: ChartColors.of(context),
      style: const TextStyle(),
      scaler: TextScaler.noScaling,
    ),
  );
}
