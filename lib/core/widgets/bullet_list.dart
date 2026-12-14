import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../theme/app_text_styles.dart';

class BulletList extends StatelessWidget {
  const BulletList({
    super.key,
    required this.items,
    this.icon = Icons.circle,
    required this.color,
    this.spacing = AppSpacing.medium,
    this.iconSize,
    this.emptyMessage,
  });

  final List<String> items;
  final IconData icon;
  final Color color;

  final double spacing;
  final double? iconSize;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final cleanItems = items
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    if (cleanItems.isEmpty) {
      if (emptyMessage == null ||
          emptyMessage!.trim().isEmpty) {
        return const SizedBox.shrink();
      }

      return Text(
        emptyMessage!,
        style: AppTextStyles.bodySmall.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    final effectiveIconSize =
        iconSize ?? (icon == Icons.circle ? 8 : 20);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(
        cleanItems.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == cleanItems.length - 1
                  ? 0
                  : spacing,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    top: icon == Icons.circle ? 7 : 2,
                  ),
                  child: Icon(
                    icon,
                    size: effectiveIconSize,
                    color: color,
                  ),
                ),

                const SizedBox(
                  width: AppSpacing.medium,
                ),

                Expanded(
                  child: Text(
                    cleanItems[index],
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}