import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import 'app_logo.dart';

class SignInHeader extends StatelessWidget {
  const SignInHeader({
    super.key,
    required this.roleName,
  });

  final String roleName;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppLogo(
          size: 76,
        ),

        const SizedBox(height: 18),

        Text(
          "$roleName Sign In",
          textAlign: TextAlign.center,
          style: AppTextStyles.displayMedium.copyWith(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          "Welcome back!\nSign in to continue your learning journey.",
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyLarge.copyWith(
            color: Colors.grey.shade600,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}