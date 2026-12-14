import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'app_logo.dart';

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({
    super.key,
    this.title = 'Loading LabeXplorer',
    this.message = 'Please wait a moment...',
    this.showLogo = true,
  });

  final String title;
  final String message;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 360,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showLogo) ...[
                const AppLogo(
                  size: 76,
                ),
                const SizedBox(
                  height: AppSpacing.xLarge,
                ),
              ],

              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.headingMedium.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),

              const SizedBox(
                height: AppSpacing.small,
              ),

              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(
                height: AppSpacing.xLarge,
              ),

              SizedBox(
                width: 180,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusRound,
                  ),
                  child: const LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: AppColors.primaryLight,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}