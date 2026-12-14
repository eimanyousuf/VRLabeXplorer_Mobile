import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 64,
    this.padding,
    this.showBackground = true,
    this.borderRadius,
    this.showShadow = true,
    this.backgroundColor = Colors.white,
  });

  final double size;
  final double? padding;
  final bool showBackground;
  final double? borderRadius;
  final bool showShadow;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final effectivePadding = padding ?? size * 0.045;

    final image = Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
      errorBuilder: (
          context,
          error,
          stackTrace,
          ) {
        return Icon(
          Icons.science_rounded,
          size: size * 0.62,
          color: AppColors.primary,
        );
      },
    );

    if (!showBackground) {
      return SizedBox.square(
        dimension: size,
        child: image,
      );
    }

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(effectivePadding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(
          borderRadius ?? AppSpacing.radiusLarge,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.70),
        ),
        boxShadow: showShadow
            ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ]
            : null,
      ),
      child: image,
    );
  }
}