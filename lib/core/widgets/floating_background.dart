import 'dart:ui';

import 'package:flutter/material.dart';

import 'floating_doodle.dart';
import 'lucide_doodle_icons.dart';

class FloatingBackground extends StatelessWidget {
  const FloatingBackground({
    super.key,
    this.child,
  });

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xffF9FAFF),
            Color(0xffEEF3FF),
            Color(0xffF8F6FF),
          ],
        ),
      ),
      child: Stack(
        children: [

          //--------------------------------------------------
          // Background Glow
          //--------------------------------------------------

          Positioned(
            top: -150,
            right: -120,
            child: _Glow(
              size: 360,
              color: const Color(0xff8B5CF6),
            ),
          ),

          Positioned(
            bottom: -140,
            left: -120,
            child: _Glow(
              size: 320,
              color: const Color(0xff60A5FA),
            ),
          ),

          Positioned(
            top: 260,
            left: -80,
            child: _Glow(
              size: 180,
              color: const Color(0xffC084FC),
            ),
          ),

          //--------------------------------------------------
          // Microscope
          //--------------------------------------------------

          const Positioned(
            top: 75,
            right: 20,
            child: FloatingDoodle(
              duration: Duration(seconds: 8),
              offset: 12,
              child: Opacity(
                opacity: 0.6,
                child: LucideDoodleIcon(
                  svg: LucideDoodleSvg.microscope,
                  size: 46,
                  color: Color(0xFF8B5CF6),
                ),
              ),
            ),
          ),

          //--------------------------------------------------
          // Test Tube
          //--------------------------------------------------

          const Positioned(
            top: 165,
            right: 24,
            child: FloatingDoodle(
              duration: Duration(seconds: 9),
              offset: 16,
              child: Opacity(
                opacity: 0.6,
                child: LucideDoodleIcon(
                  svg: LucideDoodleSvg.testTube2,
                  size: 38,
                  color: Color(0xFF60A5FA),
                ),
              ),
            ),
          ),

          //--------------------------------------------------
          // Molecule
          //--------------------------------------------------

          const Positioned(
            top: 190,
            left: 18,
            child: FloatingDoodle(
              duration: Duration(seconds: 8),
              offset: 10,
              child: Opacity(
                opacity: 0.6,
                child: LucideDoodleIcon(
                  svg: LucideDoodleSvg.atom,
                  size: 38,
                  color: Color(0xFFA78BFA),
                ),
              ),
            ),
          ),

          //--------------------------------------------------
          // Flask
          //--------------------------------------------------

          const Positioned(
            bottom: 70,
            left: 16,
            child: FloatingDoodle(
              duration: Duration(seconds: 9),
              offset: 14,
              child: Opacity(
                opacity: 0.6,
                child: LucideDoodleIcon(
                  svg: LucideDoodleSvg.flaskConical,
                  size: 46,
                  color: Color(0xFF60A5FA),
                ),
              ),
            ),
          ),

          //--------------------------------------------------
          // Books
          //--------------------------------------------------

          const Positioned(
            bottom: 65,
            right: 18,
            child: FloatingDoodle(
              duration: Duration(seconds: 8),
              offset: 14,
              child: Opacity(
                opacity: 0.6,
                child: LucideDoodleIcon(
                  svg: LucideDoodleSvg.bookOpen,
                  size: 44,
                  color: Color(0xFFC084FC),
                ),
              ),
            ),
          ),

          //--------------------------------------------------
          // Decorative molecule
          //--------------------------------------------------

          Positioned(
            bottom: 210,
            right: 42,
            child: Opacity(
              opacity: .12,
              child: Icon(
                Icons.bubble_chart_rounded,
                size: 42,
                color: Colors.deepPurple,
              ),
            ),
          ),

          //--------------------------------------------------
          // White floating circles
          //--------------------------------------------------

          ...List.generate(
            24,
                (index) {
              final size =
              index % 3 == 0 ? 8.0 : 5.0;

              return Positioned(
                left: 18 + ((index * 27) % 330),
                top: 35 + ((index * 53) % 700),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .35),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),

          //--------------------------------------------------
          // Purple dots
          //--------------------------------------------------

          ...List.generate(
            28,
                (index) {
              return Positioned(
                left: 12 + ((index * 31) % 340),
                top: 70 + ((index * 41) % 720),
                child: Container(
                  width: 3,
                  height: 3,
                  decoration: const BoxDecoration(
                    color: Color(0xffC4B5FD),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),

          //--------------------------------------------------
          // Screen
          //--------------------------------------------------

          if (child != null)
            Positioned.fill(
              child: child!,
            ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: 120,
        sigmaY: 120,
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: .13),
        ),
      ),
    );
  }
}