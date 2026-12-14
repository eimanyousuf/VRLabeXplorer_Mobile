import 'dart:ui';

import 'package:flutter/material.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 30,
    this.opacity = 0.88,
  });

  final Widget child;

  final EdgeInsetsGeometry? padding;

  final double borderRadius;

  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 22,
          sigmaY: 22,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: padding ??
              const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 30,
              ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: opacity),

            borderRadius:
            BorderRadius.circular(borderRadius),

            border: Border.all(
              color: Colors.white.withValues(alpha: .65),
              width: 1.4,
            ),

            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xff6D5DF6,
                ).withValues(alpha: .10),
                blurRadius: 40,
                spreadRadius: 2,
                offset: const Offset(
                  0,
                  18,
                ),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: .22),
                blurRadius: 12,
                offset: const Offset(
                  0,
                  -2,
                ),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}