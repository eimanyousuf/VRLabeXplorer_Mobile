import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

/// Charts for the Teacher "Track Progress" screen.
///
/// Drawn with plain [CustomPainter]s (the app has no chart package), in
/// the same style as `mini_charts.dart`. Wide charts scroll sideways
/// instead of squeezing labels; tapping a bar / point shows its exact
/// values — the phone version of the website's hover tooltip.

class ProgressSeries {
  const ProgressSeries({
    required this.name,
    required this.color,
    required this.values,
  });

  final String name;
  final Color color;
  final List<num> values;
}

class ProgressSlice {
  const ProgressSlice({
    required this.name,
    required this.value,
    required this.color,
  });

  final String name;
  final int value;
  final Color color;
}

// ============================================================
// SHARED HELPERS
// ============================================================

/// Axis maximum + tick step for a non-negative integer-ish axis.
({double max, double step}) _niceAxis(num dataMax, {int ticks = 4}) {
  if (dataMax <= 0) return (max: ticks.toDouble(), step: 1.0);

  final step = (dataMax / ticks).ceil().toDouble();
  return (max: step * ticks, step: step);
}

String _fmt(num value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}

void _paintText(
    Canvas canvas,
    String text,
    Offset anchor, {
      required TextStyle style,
      double maxWidth = 80,
      TextAlign align = TextAlign.center,
      // 0 = anchor is the left edge, 0.5 = centre, 1 = right edge.
      double anchorX = 0.5,
      double anchorY = 0,
    }) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: align,
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);

  painter.paint(
    canvas,
    Offset(
      anchor.dx - painter.width * anchorX,
      anchor.dy - painter.height * anchorY,
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items});

  final List<({String name, Color color})> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                item.name,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// The line above a chart that shows the tapped bar / point's values.
class _TooltipLine extends StatelessWidget {
  const _TooltipLine({
    required this.title,
    required this.entries,
  });

  final String? title;
  final List<({String name, Color color, num value})> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Align(
        alignment: Alignment.centerLeft,
        child: title == null
            ? Text(
          'Tap for exact values',
          style: AppTextStyles.caption.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        )
            : Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title!,
                style: AppTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              for (final e in entries)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: e.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${e.name}: ${_fmt(e.value)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// GROUPED BAR CHART (vertical)
// ============================================================

/// Website: "Practical Completion per Student" (Completed / In Progress /
/// Pending bars per student).
class GroupedBarChart extends StatefulWidget {
  const GroupedBarChart({
    super.key,
    required this.categories,
    required this.series,
    this.height = 230,
  });

  final List<String> categories;
  final List<ProgressSeries> series;
  final double height;

  @override
  State<GroupedBarChart> createState() => _GroupedBarChartState();
}

class _GroupedBarChartState extends State<GroupedBarChart> {
  int? _selected;

  static const double _left = 30;
  static const double _bottom = 30;
  static const double _top = 8;
  static const double _minGroup = 64;

  @override
  void didUpdateWidget(covariant GroupedBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = _selected;
    if (selected != null && selected >= widget.categories.length) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = widget.categories.length;

    num dataMax = 0;
    for (final s in widget.series) {
      for (final v in s.values) {
        if (v > dataMax) dataMax = v;
      }
    }
    final axis = _niceAxis(dataMax);

    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TooltipLine(
          title: selected == null ? null : widget.categories[selected],
          entries: [
            if (selected != null)
              for (final s in widget.series)
                (name: s.name, color: s.color, value: s.values[selected]),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final groupWidth = math.max(
                _minGroup,
                (constraints.maxWidth - _left - 6) / math.max(n, 1),
              );
              final width = _left + groupWidth * n + 6;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final index =
                    ((details.localPosition.dx - _left) / groupWidth)
                        .floor();
                    if (index < 0 || index >= n) return;
                    setState(() => _selected = _selected == index ? null : index);
                  },
                  child: CustomPaint(
                    size: Size(math.max(width, constraints.maxWidth),
                        widget.height),
                    painter: _BarPainter(
                      categories: widget.categories,
                      series: widget.series,
                      axisMax: axis.max,
                      step: axis.step,
                      groupWidth: groupWidth,
                      selected: selected,
                      gridColor: theme.dividerColor,
                      labelColor: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _Legend(
          items: [
            for (final s in widget.series) (name: s.name, color: s.color),
          ],
        ),
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.categories,
    required this.series,
    required this.axisMax,
    required this.step,
    required this.groupWidth,
    required this.selected,
    required this.gridColor,
    required this.labelColor,
  });

  final List<String> categories;
  final List<ProgressSeries> series;
  final double axisMax;
  final double step;
  final double groupWidth;
  final int? selected;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = _GroupedBarChartState._left;
    const bottom = _GroupedBarChartState._bottom;
    const top = _GroupedBarChartState._top;

    final plotHeight = size.height - top - bottom;
    final labelStyle = TextStyle(fontSize: 10.5, color: labelColor);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Horizontal grid + y-axis labels.
    for (var t = 0; t <= 4; t++) {
      final y = top + plotHeight * (1 - t / 4);
      canvas.drawLine(Offset(left, y), Offset(size.width, y), gridPaint);
      _paintText(
        canvas,
        _fmt(step * t),
        Offset(left - 6, y),
        style: labelStyle,
        maxWidth: left - 6,
        anchorX: 1,
        anchorY: 0.5,
      );
    }

    for (var i = 0; i < categories.length; i++) {
      final x0 = left + i * groupWidth;

      if (selected == i) {
        canvas.drawRect(
          Rect.fromLTWH(x0, top, groupWidth, plotHeight),
          Paint()..color = gridColor.withValues(alpha: 0.35),
        );
      }

      final barWidth = math.min(18.0, (groupWidth - 16) / series.length);
      final totalWidth =
          barWidth * series.length + 3 * (series.length - 1);
      var x = x0 + (groupWidth - totalWidth) / 2;

      for (final s in series) {
        final value = i < s.values.length ? s.values[i].toDouble() : 0.0;
        final height = plotHeight * (value / axisMax).clamp(0.0, 1.0);

        if (height > 0) {
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(x, top + plotHeight - height, barWidth, height),
              topLeft: const Radius.circular(4),
              topRight: const Radius.circular(4),
            ),
            Paint()..color = s.color,
          );
        }
        x += barWidth + 3;
      }

      _paintText(
        canvas,
        categories[i],
        Offset(x0 + groupWidth / 2, top + plotHeight + 8),
        style: labelStyle,
        maxWidth: groupWidth - 6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) => true;
}

// ============================================================
// LINE CHART
// ============================================================

/// Website: "Average Marks per Student" and "Activity Trend".
class ProgressLineChart extends StatefulWidget {
  const ProgressLineChart({
    super.key,
    required this.categories,
    required this.series,
    this.height = 230,
    this.fixedMax,
    this.pointSpacing = 56,
  });

  final List<String> categories;
  final List<ProgressSeries> series;
  final double height;

  /// e.g. 100 for percentage charts (ticks 0 / 25 / 50 / 75 / 100).
  final double? fixedMax;

  /// Minimum horizontal room per point; wider charts scroll sideways.
  final double pointSpacing;

  @override
  State<ProgressLineChart> createState() => _ProgressLineChartState();
}

class _ProgressLineChartState extends State<ProgressLineChart> {
  int? _selected;

  static const double _left = 30;
  static const double _bottom = 30;
  static const double _top = 10;

  @override
  void didUpdateWidget(covariant ProgressLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = _selected;
    if (selected != null && selected >= widget.categories.length) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = widget.categories.length;

    double axisMax;
    double step;
    if (widget.fixedMax != null) {
      axisMax = widget.fixedMax!;
      step = axisMax / 4;
    } else {
      num dataMax = 0;
      for (final s in widget.series) {
        for (final v in s.values) {
          if (v > dataMax) dataMax = v;
        }
      }
      final axis = _niceAxis(dataMax);
      axisMax = axis.max;
      step = axis.step;
    }

    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TooltipLine(
          title: selected == null ? null : widget.categories[selected],
          entries: [
            if (selected != null)
              for (final s in widget.series)
                (name: s.name, color: s.color, value: s.values[selected]),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final spacing = math.max(
                widget.pointSpacing,
                (constraints.maxWidth - _left - 6) / math.max(n, 1),
              );
              final width = _left + spacing * n + 6;

              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final index =
                    ((details.localPosition.dx - _left) / spacing).floor();
                    if (index < 0 || index >= n) return;
                    setState(() => _selected = _selected == index ? null : index);
                  },
                  child: CustomPaint(
                    size: Size(math.max(width, constraints.maxWidth),
                        widget.height),
                    painter: _LinePainter(
                      categories: widget.categories,
                      series: widget.series,
                      axisMax: axisMax,
                      step: step,
                      spacing: spacing,
                      selected: selected,
                      gridColor: theme.dividerColor,
                      labelColor: theme.colorScheme.onSurfaceVariant,
                      surface: theme.colorScheme.surface,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _Legend(
          items: [
            for (final s in widget.series) (name: s.name, color: s.color),
          ],
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.categories,
    required this.series,
    required this.axisMax,
    required this.step,
    required this.spacing,
    required this.selected,
    required this.gridColor,
    required this.labelColor,
    required this.surface,
  });

  final List<String> categories;
  final List<ProgressSeries> series;
  final double axisMax;
  final double step;
  final double spacing;
  final int? selected;
  final Color gridColor;
  final Color labelColor;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    const left = _ProgressLineChartState._left;
    const bottom = _ProgressLineChartState._bottom;
    const top = _ProgressLineChartState._top;

    final plotHeight = size.height - top - bottom;
    final labelStyle = TextStyle(fontSize: 10.5, color: labelColor);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var t = 0; t <= 4; t++) {
      final y = top + plotHeight * (1 - t / 4);
      canvas.drawLine(Offset(left, y), Offset(size.width, y), gridPaint);
      _paintText(
        canvas,
        _fmt(step * t),
        Offset(left - 6, y),
        style: labelStyle,
        maxWidth: left - 6,
        anchorX: 1,
        anchorY: 0.5,
      );
    }

    double xAt(int i) => left + (i + 0.5) * spacing;
    double yAt(num v) =>
        top + plotHeight * (1 - (v / axisMax).clamp(0.0, 1.0));

    if (selected != null) {
      canvas.drawLine(
        Offset(xAt(selected!), top),
        Offset(xAt(selected!), top + plotHeight),
        Paint()
          ..color = gridColor
          ..strokeWidth = 1.5,
      );
    }

    for (final s in series) {
      if (s.values.isEmpty) continue;

      final linePaint = Paint()
        ..color = s.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      for (var i = 0; i < s.values.length; i++) {
        final p = Offset(xAt(i), yAt(s.values[i]));
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, linePaint);

      for (var i = 0; i < s.values.length; i++) {
        final p = Offset(xAt(i), yAt(s.values[i]));
        final isSelected = selected == i;

        canvas.drawCircle(p, isSelected ? 6 : 4.5, Paint()..color = surface);
        canvas.drawCircle(p, isSelected ? 4.5 : 3.2, Paint()..color = s.color);
      }
    }

    for (var i = 0; i < categories.length; i++) {
      _paintText(
        canvas,
        categories[i],
        Offset(xAt(i), top + plotHeight + 8),
        style: labelStyle,
        maxWidth: spacing - 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => true;
}

// ============================================================
// PIE CHART
// ============================================================

/// Website: "Overall Status Distribution" and "Score Distribution".
class ProgressPieChart extends StatelessWidget {
  const ProgressPieChart({
    super.key,
    required this.slices,
    this.showValuesOnSlices = false,
    this.diameter = 190,
  });

  final List<ProgressSlice> slices;

  /// false: slices show "NN%"; true: slices show the raw count.
  final bool showValuesOnSlices;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = slices.fold<int>(0, (sum, s) => sum + s.value);

    return Column(
      children: [
        Center(
          child: SizedBox(
            width: diameter,
            height: diameter,
            child: CustomPaint(
              painter: _PiePainter(
                slices: slices,
                showValues: showValuesOnSlices,
                emptyColor: theme.dividerColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final s in slices)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: s.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    total == 0
                        ? '${s.name}: ${s.value}'
                        : '${s.name}: ${s.value} '
                        '(${(s.value / total * 100).round()}%)',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _PiePainter extends CustomPainter {
  _PiePainter({
    required this.slices,
    required this.showValues,
    required this.emptyColor,
  });

  final List<ProgressSlice> slices;
  final bool showValues;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.value);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total == 0) {
      canvas.drawCircle(center, radius, Paint()..color = emptyColor);
      return;
    }

    var start = -math.pi / 2;

    for (final s in slices) {
      if (s.value <= 0) continue;

      final sweep = 2 * math.pi * s.value / total;

      canvas.drawArc(rect, start, sweep, true, Paint()..color = s.color);

      // White separators (skipped when one slice fills the pie).
      if (slices.where((e) => e.value > 0).length > 1) {
        canvas.drawArc(
          rect,
          start,
          sweep,
          true,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }

      // Website: zero / tiny slices get no label (they'd overlap).
      if (s.value / total >= 0.07) {
        final mid = start + sweep / 2;
        final labelCenter = Offset(
          center.dx + math.cos(mid) * radius * 0.62,
          center.dy + math.sin(mid) * radius * 0.62,
        );

        _paintText(
          canvas,
          showValues ? '${s.value}' : '${(s.value / total * 100).round()}%',
          labelCenter,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
          anchorX: 0.5,
          anchorY: 0.5,
        );
      }

      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PiePainter old) => true;
}

// ============================================================
// PAIRED HORIZONTAL BARS (per-item rows)
// ============================================================

class PairBarItem {
  const PairBarItem({
    required this.label,
    required this.first,
    required this.second,
  });

  final String label;
  final int first;
  final int second;
}

/// Website: "Attempts per Quiz" — a horizontal bar chart with Attempted
/// and Pending bars per quiz. On a phone each quiz gets its own row with
/// the full title above its two bars, so long titles are never clipped.
class PairBarList extends StatelessWidget {
  const PairBarList({
    super.key,
    required this.items,
    required this.firstName,
    required this.firstColor,
    required this.secondName,
    required this.secondColor,
  });

  final List<PairBarItem> items;
  final String firstName;
  final Color firstColor;
  final String secondName;
  final Color secondColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    var maxValue = 1;
    for (final item in items) {
      maxValue = math.max(maxValue, math.max(item.first, item.second));
    }

    Widget bar(int value, Color color) {
      return Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth * value / maxValue;

                return Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    height: 12,
                    width: value == 0 ? 0 : math.max(width, 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(5),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          Text(
            items[i].label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          bar(items[i].first, firstColor),
          const SizedBox(height: 4),
          bar(items[i].second, secondColor),
        ],
        const SizedBox(height: 14),
        _Legend(
          items: [
            (name: firstName, color: firstColor),
            (name: secondName, color: secondColor),
          ],
        ),
      ],
    );
  }
}
