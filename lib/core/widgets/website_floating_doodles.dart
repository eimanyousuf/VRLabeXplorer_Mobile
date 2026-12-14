import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../constants/app_colors.dart';
import 'lucide_doodle_icons.dart';

/// One entry from the website's `DOODLE_LAYOUT` array — a fixed, "hand
/// scattered" position for one floating icon.
class WebsiteDoodleSpec {
  const WebsiteDoodleSpec({
    required this.top,
    required this.left,
    required this.size,
    required this.rotationDeg,
    required this.delaySeconds,
    required this.speedSeconds,
  });

  /// Fractional position (0..1) within the background, matching the
  /// website's percentage-based top/left.
  final double top;
  final double left;
  final double size;
  final double rotationDeg;
  final double delaySeconds;
  final double speedSeconds;
}

/// Rainbow palette the website cycles through every 6 icons, regardless
/// of `colorScheme` (the floating doodles always use the full rainbow —
/// only the mascot color changes with `colorScheme`).
const List<Color> kDoodleRainbow = [
  Color(0xFFFF6B6B), // coral
  Color(0xFFFFD93D), // sunny yellow
  Color(0xFF6BCB77), // mint
  Color(0xFF4D96FF), // sky blue
  Color(0xFFA66DD4), // purple
  Color(0xFFFF8FB1), // pink
];

/// Website's DOODLE_LAYOUT, in original desktop-viewport percentages
/// (all 15 entries — density="medium" screens should pass
/// `layout.take(11)`, "high" should pass all 15, matching the website's
/// DENSITY_COUNT).
const List<WebsiteDoodleSpec> kWebsiteDoodleLayout = [
  WebsiteDoodleSpec(top: 0.06, left: 0.08, size: 34, rotationDeg: -12, delaySeconds: 0.0, speedSeconds: 7.0),
  WebsiteDoodleSpec(top: 0.14, left: 0.82, size: 28, rotationDeg: 18, delaySeconds: 0.6, speedSeconds: 8.5),
  WebsiteDoodleSpec(top: 0.24, left: 0.04, size: 22, rotationDeg: 6, delaySeconds: 1.1, speedSeconds: 6.2),
  WebsiteDoodleSpec(top: 0.32, left: 0.92, size: 40, rotationDeg: -20, delaySeconds: 0.3, speedSeconds: 9.0),
  WebsiteDoodleSpec(top: 0.46, left: 0.10, size: 26, rotationDeg: 10, delaySeconds: 1.6, speedSeconds: 7.4),
  WebsiteDoodleSpec(top: 0.58, left: 0.88, size: 30, rotationDeg: -8, delaySeconds: 0.9, speedSeconds: 8.0),
  WebsiteDoodleSpec(top: 0.68, left: 0.06, size: 36, rotationDeg: 22, delaySeconds: 0.2, speedSeconds: 6.8),
  WebsiteDoodleSpec(top: 0.76, left: 0.78, size: 24, rotationDeg: -16, delaySeconds: 1.3, speedSeconds: 7.9),
  WebsiteDoodleSpec(top: 0.86, left: 0.14, size: 28, rotationDeg: 14, delaySeconds: 0.7, speedSeconds: 8.7),
  WebsiteDoodleSpec(top: 0.90, left: 0.60, size: 20, rotationDeg: -6, delaySeconds: 1.8, speedSeconds: 6.5),
  WebsiteDoodleSpec(top: 0.04, left: 0.48, size: 24, rotationDeg: 8, delaySeconds: 1.0, speedSeconds: 7.6),
  WebsiteDoodleSpec(top: 0.52, left: 0.48, size: 18, rotationDeg: -10, delaySeconds: 1.4, speedSeconds: 9.2),
  WebsiteDoodleSpec(top: 0.20, left: 0.60, size: 26, rotationDeg: 16, delaySeconds: 0.5, speedSeconds: 7.1),
  WebsiteDoodleSpec(top: 0.40, left: 0.76, size: 20, rotationDeg: -18, delaySeconds: 1.2, speedSeconds: 8.3),
  WebsiteDoodleSpec(top: 0.82, left: 0.40, size: 30, rotationDeg: 12, delaySeconds: 0.4, speedSeconds: 6.9),
];

const double kDoodleBaseOpacityVisible = 0.55; // opacityLevel="visible"
const Color kMascotColorBlue = Color(0xFF4D96FF); // colorScheme="blue"/"mixed"
const Color kMascotColorEmerald = Color(0xFF2ECC71); // colorScheme="emerald"

/// Website-matching animated background: the rainbow icon field plus the
/// bobbing/blinking test-tube mascot, ported 1:1 from the website's
/// `FloatingLabDoodles` component (icons, colors, and motion) using the
/// exact Lucide SVG source rather than an approximation with Material
/// Icons.
///
/// [layout] controls which positions are used — pass a screen-specific
/// list (e.g. pulled in near a card, or the original website spread)
/// since a fixed desktop layout doesn't always suit every phone screen
/// shape.
class WebsiteFloatingDoodles extends StatefulWidget {
  const WebsiteFloatingDoodles({
    super.key,
    required this.layout,
    this.isDark = false,
    this.baseOpacity = kDoodleBaseOpacityVisible,
    this.showMascot = true,
    this.mascotColor = kMascotColorBlue,
    this.lightGradientColors,
  });

  final List<WebsiteDoodleSpec> layout;
  final bool isDark;
  final double baseOpacity;
  final bool showMascot;
  final Color mascotColor;

  /// Overrides the light-mode background gradient (top-left to
  /// bottom-right). Defaults to the website's own
  /// `blue-50 -> blue-100 -> indigo-100`; pass a different set of
  /// colors for a screen that shouldn't look identical to the others.
  /// Has no effect when [isDark] is true.
  final List<Color>? lightGradientColors;

  @override
  State<WebsiteFloatingDoodles> createState() =>
      _WebsiteFloatingDoodlesState();
}

class _WebsiteFloatingDoodlesState extends State<WebsiteFloatingDoodles>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() {
        _elapsedSeconds = elapsed.inMicroseconds / 1e6;
      });
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Mirrors the website's CSS keyframes: before its delay elapses an
  /// icon sits at rest (phase 0); once running it loops 0->1 every
  /// `speedSeconds`, same as `animation-delay` + `animation-duration`.
  double _phaseFor(double delaySeconds, double speedSeconds) {
    final t = _elapsedSeconds - delaySeconds;
    if (t <= 0) return 0.0;
    final mod = t % speedSeconds;
    return mod / speedSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: widget.isDark
            ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkBackground,
            Color(0xFF0D1326),
            AppColors.darkBackground,
          ],
        )
        // Matches the website's `bg-gradient-to-br from-blue-50
        // via-blue-100 to-indigo-100` by default, unless overridden.
            : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.lightGradientColors ??
              const [
                Color(0xFFEFF6FF), // Tailwind blue-50
                Color(0xFFDBEAFE), // Tailwind blue-100
                Color(0xFFE0E7FF), // Tailwind indigo-100
              ],
        ),
      ),
      child: Stack(
        children: [
          for (var i = 0; i < widget.layout.length; i++)
            Builder(
              builder: (context) {
                final spec = widget.layout[i];
                final phase = _phaseFor(spec.delaySeconds, spec.speedSeconds);
                // lx-float: translateY 0 -> -16 -> 0, rotate rot -> rot+6 -> rot
                final liftPx = -16 * math.sin(phase * math.pi);
                final rotationRad =
                    (spec.rotationDeg + 6 * math.sin(phase * math.pi)) *
                        math.pi /
                        180;
                final svg =
                LucideDoodleSvg.cycle[i % LucideDoodleSvg.cycle.length];
                final color = kDoodleRainbow[i % kDoodleRainbow.length];

                return Positioned(
                  top: spec.top * size.height,
                  left: spec.left * size.width,
                  child: Transform.translate(
                    offset: Offset(0, liftPx),
                    child: Transform.rotate(
                      angle: rotationRad,
                      child: Opacity(
                        opacity: widget.baseOpacity,
                        child: LucideDoodleIcon(
                          svg: svg,
                          size: spec.size,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (widget.showMascot)
            Positioned(
              bottom: size.height * 0.06,
              right: size.width * 0.07,
              child: _TestTubeMascot(
                elapsedSeconds: _elapsedSeconds,
                color: widget.mascotColor,
              ),
            ),
        ],
      ),
    );
  }
}

/// The website's "signature element": a bobbing, blinking test-tube
/// mascot, hand-painted from the exact inline SVG in
/// FloatingLabDoodles.tsx (tube body, liquid fill, bubbles, neck rim,
/// blinking eyes, mouth, cheeks) so the per-frame eye-blink animation
/// can run without re-parsing SVG text every frame.
class _TestTubeMascot extends StatelessWidget {
  const _TestTubeMascot({required this.elapsedSeconds, required this.color});

  final double elapsedSeconds;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const bobDuration = 3.6;
    const blinkDuration = 4.5;

    final bobPhase = (elapsedSeconds % bobDuration) / bobDuration;
    final bobY = -10 * math.sin(bobPhase * math.pi);
    final bobRotationRad =
        (-4 * math.cos(bobPhase * 2 * math.pi)) * math.pi / 180;

    final blinkPhase = (elapsedSeconds % blinkDuration) / blinkDuration;
    double eyeScaleY;
    if (blinkPhase < 0.92) {
      eyeScaleY = 1.0;
    } else if (blinkPhase < 0.96) {
      final t = (blinkPhase - 0.92) / 0.04;
      eyeScaleY = 1.0 - t * 0.9;
    } else {
      final t = (blinkPhase - 0.96) / 0.04;
      eyeScaleY = 0.1 + t * 0.9;
    }

    return Opacity(
      opacity: 0.85, // opacityLevel="visible"
      child: Transform.translate(
        offset: Offset(0, bobY),
        child: Transform.rotate(
          angle: bobRotationRad,
          child: CustomPaint(
            size: const Size(72, 96),
            painter: _TestTubeMascotPainter(
              color: color,
              eyeScaleY: eyeScaleY,
            ),
          ),
        ),
      ),
    );
  }
}

class _TestTubeMascotPainter extends CustomPainter {
  _TestTubeMascotPainter({required this.color, required this.eyeScaleY});

  final Color color;
  final double eyeScaleY;

  @override
  void paint(Canvas canvas, Size size) {
    // tube body: M24 6 H48 V54 C48 74 36 90 36 90 C36 90 24 74 24 54 V6 Z
    final bodyPath = Path()
      ..moveTo(24, 6)
      ..lineTo(48, 6)
      ..lineTo(48, 54)
      ..cubicTo(48, 74, 36, 90, 36, 90)
      ..cubicTo(36, 90, 24, 74, 24, 54)
      ..lineTo(24, 6)
      ..close();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // liquid fill: M26 46 C26 46 30 50 36 50 C42 50 46 46 46 46 V54
    //              C46 72 36 86 36 86 C36 86 26 72 26 54 V46 Z
    final liquidPath = Path()
      ..moveTo(26, 46)
      ..cubicTo(26, 46, 30, 50, 36, 50)
      ..cubicTo(42, 50, 46, 46, 46, 46)
      ..lineTo(46, 54)
      ..cubicTo(46, 72, 36, 86, 36, 86)
      ..cubicTo(36, 86, 26, 72, 26, 54)
      ..lineTo(26, 46)
      ..close();
    canvas.drawPath(
      liquidPath,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.fill,
    );

    // bubbles
    canvas.drawCircle(
      const Offset(31, 40),
      2.4,
      Paint()..color = color.withValues(alpha: 0.5),
    );
    canvas.drawCircle(
      const Offset(40, 35),
      1.8,
      Paint()..color = color.withValues(alpha: 0.5),
    );
    canvas.drawCircle(
      const Offset(35, 30),
      1.4,
      Paint()..color = color.withValues(alpha: 0.5),
    );

    // neck rim: rect x21 y3 w30 h6 rx3
    final neckRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(21, 3, 30, 6),
      const Radius.circular(3),
    );
    canvas.drawRRect(neckRRect, Paint()..color = color);

    // face: eyes, blinking via a per-frame scaleY around their own centers
    const eyeColor = Color(0xFF1F2937);
    void drawEye(Offset center) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(1, eyeScaleY);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 4.8, height: 6),
        Paint()..color = eyeColor,
      );
      canvas.restore();
    }

    drawEye(const Offset(31, 58));
    drawEye(const Offset(41, 58));

    // mouth: M31 66 Q36 70 41 66
    final mouthPath = Path()
      ..moveTo(31, 66)
      ..quadraticBezierTo(36, 70, 41, 66);
    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // cheeks
    const cheekColor = Color(0xFFFF8FB1);
    canvas.drawCircle(
      const Offset(27, 63),
      2,
      Paint()..color = cheekColor.withValues(alpha: 0.6),
    );
    canvas.drawCircle(
      const Offset(45, 63),
      2,
      Paint()..color = cheekColor.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _TestTubeMascotPainter oldDelegate) {
    return oldDelegate.eyeScaleY != eyeScaleY || oldDelegate.color != color;
  }
}
