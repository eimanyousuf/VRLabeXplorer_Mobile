import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The student portal's floating bottom tab bar — Home / Labs / AI /
/// Profile. Originally private to `student_shell.dart`; pulled out
/// here, unchanged in design and behavior, so screens pushed on top of
/// the shell (like a subject's Virtual Lab screen) can show the exact
/// same bar and let the person switch tabs directly from there.
class StudentBottomNav extends StatelessWidget {
  const StudentBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(
        16,
        0,
        16,
        12,
      ),
      // The nav labels are deliberately excluded from the system's
      // text-scale setting: at larger accessibility text sizes the
      // label was tall enough to overflow this compact bar. Icon +
      // selected/unselected color already carries the meaning, so
      // locking the label's scale keeps the bar's height reliable
      // without changing how it looks at the default text size.
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(1.0),
        ),
        child: Container(
          height: 70,
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface.withValues(alpha: 0.96)
                : AppColors.glassLight,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.border.withValues(alpha: 0.90),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: isDark ? 0.32 : 0.12,
                ),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _StudentNavItem(
                  index: 0,
                  selectedIndex: selectedIndex,
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: 'Home',
                  onTap: onSelected,
                ),
              ),
              Expanded(
                child: _StudentNavItem(
                  index: 1,
                  selectedIndex: selectedIndex,
                  icon: Icons.science_outlined,
                  selectedIcon: Icons.science_rounded,
                  label: 'Labs',
                  onTap: onSelected,
                ),
              ),
              Expanded(
                child: _StudentNavItem(
                  index: 2,
                  selectedIndex: selectedIndex,
                  icon: Icons.auto_awesome_outlined,
                  selectedIcon: Icons.auto_awesome_rounded,
                  label: 'AI',
                  onTap: onSelected,
                ),
              ),
              Expanded(
                child: _StudentNavItem(
                  index: 3,
                  selectedIndex: selectedIndex,
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: 'Profile',
                  onTap: onSelected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentNavItem extends StatelessWidget {
  const _StudentNavItem({
    required this.index,
    required this.selectedIndex,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
  });

  final int index;
  final int selectedIndex;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final ValueChanged<int> onTap;

  bool get _isSelected => index == selectedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final selectedColor = isDark
        ? AppColors.sciencePurple
        : AppColors.primary;

    final unselectedColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: _isSelected
                ? selectedColor.withValues(
              alpha: isDark ? 0.20 : 0.11,
            )
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: _isSelected ? 1.08 : 1,
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  _isSelected ? selectedIcon : icon,
                  size: 22,
                  color: _isSelected
                      ? selectedColor
                      : unselectedColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: _isSelected
                      ? selectedColor
                      : unselectedColor,
                  fontWeight: _isSelected
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
