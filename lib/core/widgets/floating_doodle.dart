import 'dart:math' as math;

import 'package:flutter/material.dart';

class FloatingDoodle extends StatefulWidget {
  const FloatingDoodle({
    super.key,
    required this.child,
    required this.duration,
    required this.offset,
    this.rotation = 0.03,
    this.scaleAmount = 0.025,
  });

  final Widget child;
  final Duration duration;

  /// Vertical floating distance
  final double offset;

  /// Maximum rotation in radians
  final double rotation;

  /// Scale animation amount
  final double scaleAmount;

  @override
  State<FloatingDoodle> createState() =>
      _FloatingDoodleState();
}

class _FloatingDoodleState extends State<FloatingDoodle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final value = Curves.easeInOut.transform(
          _controller.value,
        );

        final translateY =
            math.sin(value * math.pi) *
                widget.offset;

        final rotation =
            (value - 0.5) *
                widget.rotation;

        final scale =
            1 +
                ((value - 0.5) *
                    widget.scaleAmount);

        return Transform.translate(
          offset: Offset(
            0,
            -translateY,
          ),
          child: Transform.rotate(
            angle: rotation,
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
    );
  }
}