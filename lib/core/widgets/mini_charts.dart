import 'package:flutter/material.dart';

import '../../models/dashboard_stats.dart';
import '../theme/app_text_styles.dart';

const Color kChartCompletedColor = Color(0xFF10B981);
const Color kChartPendingColor = Color(0xFFF59E0B);
const Color kChartLineColor = Color(0xFF6366F1);

/// Weekly Progress Trend — a line chart of practicals completed per
/// week over the last 6 weeks.
class WeeklyTrendChart extends StatelessWidget {
  const WeeklyTrendChart({super.key, required this.points});

  final List<WeeklyPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = points
        .map((p) => p.completed)
        .fold<int>(0, (a, b) => a > b ? a : b);
    final axisMax = maxValue < 4 ? 4 : maxValue;

    return SizedBox(
      height: 250,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: _LineChartPainter(
                  points: points,
                  axisMax: axisMax,
                  gridColor: theme.dividerColor,
                  labelColor: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final p in points)
                  Text(
                    p.label,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(color: kChartLineColor),
                const SizedBox(width: 6),
                Text(
                  'Practicals Completed',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.points,
    required this.axisMax,
    required this.gridColor,
    required this.labelColor,
  });

  final List<WeeklyPoint> points;
  final int axisMax;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftPad = 26.0;
    const topPad = 8.0;
    const bottomPad = 8.0;
    final chartWidth = size.width - leftPad;
    final chartHeight = size.height - topPad - bottomPad;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    final labelStyle = TextStyle(color: labelColor, fontSize: 10);

    const gridLines = 4;
    for (var i = 0; i <= gridLines; i++) {
      final y = topPad + chartHeight * (i / gridLines);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width, y),
        gridPaint,
      );

      final value = (axisMax * (1 - i / gridLines)).round();
      final tp = TextPainter(
        text: TextSpan(text: '$value', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final stepX = points.length > 1
        ? chartWidth / (points.length - 1)
        : chartWidth;

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = leftPad + stepX * i;
      final ratio = axisMax == 0 ? 0.0 : points[i].completed / axisMax;
      final y = topPad + chartHeight * (1 - ratio);
      offsets.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..color = kChartLineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final o in offsets.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, linePaint);

    final dotFill = Paint()..color = kChartLineColor;
    final dotStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final o in offsets) {
      canvas.drawCircle(o, 4.5, dotFill);
      canvas.drawCircle(o, 4.5, dotStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.axisMax != axisMax;
  }
}

/// Subject-wise Progress — grouped bar chart of completed vs. pending
/// practicals per subject.
class SubjectBarChart extends StatelessWidget {
  const SubjectBarChart({super.key, required this.data});

  final List<SubjectProgress> data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxValue = data
        .expand((d) => [d.completed, d.pending])
        .fold<int>(0, (a, b) => a > b ? a : b);
    final axisMax = maxValue < 4 ? 4 : maxValue;

    return SizedBox(
      height: 250,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final d in data)
                  Expanded(
                    child: _SubjectBarGroup(
                      progress: d,
                      axisMax: axisMax,
                      gridColor: theme.dividerColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(color: kChartCompletedColor),
              const SizedBox(width: 6),
              Text(
                'Completed',
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              _LegendDot(color: kChartPendingColor),
              const SizedBox(width: 6),
              Text(
                'Pending',
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubjectBarGroup extends StatelessWidget {
  const _SubjectBarGroup({
    required this.progress,
    required this.axisMax,
    required this.gridColor,
  });

  final SubjectProgress progress;
  final int axisMax;
  final Color gridColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight = constraints.maxHeight;

              double barHeight(int value) {
                if (axisMax == 0) return 0;
                return maxHeight * (value / axisMax);
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _GridLinesPainter(color: gridColor),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                      ),
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        crossAxisAlignment:
                        CrossAxisAlignment.end,
                        children: [
                          _Bar(
                            height: barHeight(progress.completed),
                            color: kChartCompletedColor,
                            value: progress.completed,
                          ),
                          const SizedBox(width: 5),
                          _Bar(
                            height: barHeight(progress.pending),
                            color: kChartPendingColor,
                            value: progress.pending,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          progress.subject,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.height,
    required this.color,
    required this.value,
  });

  final double height;
  final Color color;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value > 0)
          Text(
            '$value',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        const SizedBox(height: 2),
        Container(
          width: 20,
          height: height < 0 ? 0.0 : height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(4),
            ),
          ),
        ),
      ],
    );
  }
}

class _GridLinesPainter extends CustomPainter {
  _GridLinesPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const lines = 4;
    for (var i = 0; i <= lines; i++) {
      final y = size.height * (i / lines);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridLinesPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Completion Overview — a donut chart of completed vs. pending +
/// in-progress practicals.
class CompletionPieChart extends StatelessWidget {
  const CompletionPieChart({
    super.key,
    required this.completed,
    required this.pending,
  });

  final int completed;
  final int pending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = completed + pending;

    return SizedBox(
      height: 250,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SizedBox(
                width: 190,
                height: 190,
                child: CustomPaint(
                  painter: _PieChartPainter(
                    completed: completed,
                    pending: pending,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style: AppTextStyles.statMedium.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          'Total',
                          style: AppTextStyles.bodySmall.copyWith(
                            color:
                            theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _LegendDot(color: kChartCompletedColor),
              const SizedBox(width: 6),
              Text(
                'Completed: $completed',
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              _LegendDot(color: kChartPendingColor),
              const SizedBox(width: 6),
              Text(
                'Pending: $pending',
                style: AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  _PieChartPainter({required this.completed, required this.pending});

  final int completed;
  final int pending;

  @override
  void paint(Canvas canvas, Size size) {
    final total = completed + pending;
    if (total == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 30.0;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    final completedSweep = (completed / total) * 6.28318530718;
    final pendingSweep = (pending / total) * 6.28318530718;

    final completedPaint = Paint()
      ..color = kChartCompletedColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final pendingPaint = Paint()
      ..color = kChartPendingColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    const start = -1.5707963268; // -90deg, 12 o'clock

    if (completed > 0) {
      canvas.drawArc(
        rect,
        start,
        completedSweep,
        false,
        completedPaint,
      );
    }
    if (pending > 0) {
      canvas.drawArc(
        rect,
        start + completedSweep,
        pendingSweep,
        false,
        pendingPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.completed != completed ||
        oldDelegate.pending != pending;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Shared "no data yet" placeholder used by all three chart cards,
/// matching the website's empty states.
class ChartEmptyState extends StatelessWidget {
  const ChartEmptyState({
    super.key,
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 40,
              color: theme.colorScheme.onSurfaceVariant
                  .withValues(alpha: 0.4),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
