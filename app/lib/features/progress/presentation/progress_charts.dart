import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

/// Shared chart styling for the Progress tab: theme colours, no chart
/// junk (no borders, light grid), and no animation under reduce motion.

/// Whole numbers without decimals, others with one ("20", "15.5").
String _axisNumber(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

/// A date-based line: optional raw dots plus a main line.
class VLineChart extends StatelessWidget {
  const VLineChart({
    required this.line,
    required this.semanticLabel,
    super.key,
    this.dots = const [],
    this.height = 160,
    this.unit = '',
    this.curved = true,
  });

  /// Smooth line (averages); straight segments for stepwise data.
  final bool curved;

  /// Main series (e.g. 7-day average), oldest first.
  final List<({DateTime date, double value})> line;

  /// Optional raw points drawn as small dots behind the line.
  final List<({DateTime date, double value})> dots;
  final String semanticLabel;
  final double height;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final all = [...line, ...dots];
    final t0 = all.map((p) => p.date).reduce((a, b) => a.isBefore(b) ? a : b);
    double x(DateTime d) => d.difference(t0).inHours / 24;
    final ys = all.map((p) => p.value);
    final lo = ys.reduce(math.min);
    final hi = ys.reduce(math.max);
    final pad = math.max((hi - lo) * 0.15, 0.5);
    final maxX = all.map((p) => x(p.date)).reduce(math.max);
    final fmt = DateFormat('d MMM');

    LineChartBarData series(
      List<({DateTime date, double value})> pts, {
      required bool main,
    }) => LineChartBarData(
      spots: [for (final p in pts) FlSpot(x(p.date), p.value)],
      color: main ? c.primary : c.muted.withValues(alpha: 0.6),
      barWidth: main ? 3 : 0,
      isCurved: curved && main && pts.length > 2,
      preventCurveOverShooting: true,
      dotData: FlDotData(
        show: !main || pts.length < 12,
        getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
          radius: main ? 3.5 : 2.5,
          color: main ? c.primary : c.muted.withValues(alpha: 0.7),
          strokeWidth: 0,
        ),
      ),
    );

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        height: height,
        // Room for the last date label, centred on the right edge.
        padding: const EdgeInsets.only(right: 20),
        child: LineChart(
          LineChartData(
            minY: lo - pad,
            maxY: hi + pad,
            minX: 0,
            maxX: math.max(maxX, 1),
            lineBarsData: [
              if (dots.isNotEmpty) series(dots, main: false),
              series(line, main: true),
            ],
            lineTouchData: const LineTouchData(enabled: false),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: c.border, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (v, meta) => v == meta.min || v == meta.max
                      ? const SizedBox.shrink()
                      : Text(
                          '${_axisNumber(v)}$unit',
                          style: context.type.caption.copyWith(fontSize: 11),
                        ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  interval: math.max(maxX / 3, 1),
                  getTitlesWidget: (v, meta) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      fmt.format(t0.add(Duration(hours: (v * 24).round()))),
                      style: context.type.caption.copyWith(fontSize: 11),
                    ),
                  ),
                ),
              ),
            ),
          ),
          duration: context.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 250),
        ),
      ),
    );
  }
}

/// Simple bars with a label under each (e.g. weeks).
class VBarChart extends StatelessWidget {
  const VBarChart({
    required this.values,
    required this.labels,
    required this.semanticLabel,
    super.key,
    this.height = 140,
    this.highlightLast = true,
  });

  final List<double> values;
  final List<String> labels;
  final String semanticLabel;
  final double height;
  final bool highlightLast;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maxY = math.max(values.fold<double>(0, math.max), 1).toDouble();
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: BarChart(
          BarChartData(
            maxY: maxY * 1.15,
            barGroups: [
              for (var i = 0; i < values.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: values[i],
                      width: 14,
                      color: highlightLast && i == values.length - 1
                          ? c.primary
                          : c.primary.withValues(alpha: 0.45),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ],
                ),
            ],
            barTouchData: const BarTouchData(enabled: false),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: c.border, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (v, meta) =>
                      v == meta.max || v != v.roundToDouble()
                      ? const SizedBox.shrink()
                      : Text(
                          v.toInt().toString(),
                          style: context.type.caption.copyWith(fontSize: 11),
                        ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (v, meta) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      labels[v.toInt()],
                      style: context.type.caption.copyWith(fontSize: 11),
                    ),
                  ),
                ),
              ),
            ),
          ),
          duration: context.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 250),
        ),
      ),
    );
  }
}
