import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const SizedBox(height: 10),

              const Text(
                "Welcome Back 👋",
                style: AppTextStyles.headingLarge,
              ),

              const SizedBox(height: 6),

              const Text(
                "Ready for today's virtual experiments?",
                style: AppTextStyles.bodyMedium,
              ),

              const SizedBox(height: 30),

              _DashboardCard(
                title: "Today's Labs",
                value: "3",
                icon: Icons.science,
                color: AppColors.student,
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                title: "Completed",
                value: "12",
                icon: Icons.check_circle,
                color: Colors.green,
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                title: "AI Assistance",
                value: "Available",
                icon: Icons.smart_toy,
                color: Colors.orange,
              ),

              const SizedBox(height: 30),

              const Text(
                "Quick Actions",
                style: AppTextStyles.headingMedium,
              ),

              const SizedBox(height: 16),

              Row(
                children: [

                  Expanded(
                    child: _QuickAction(
                      icon: Icons.science,
                      title: "Open Labs",
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: _QuickAction(
                      icon: Icons.smart_toy,
                      title: "Ask AI",
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: [

                  Expanded(
                    child: _QuickAction(
                      icon: Icons.history,
                      title: "Recent Labs",
                    ),
                  ),

                  const SizedBox(width: 14),

                  Expanded(
                    child: _QuickAction(
                      icon: Icons.person,
                      title: "Profile",
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {

  const _DashboardCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.all(22),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),

        boxShadow: [

          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 18,
            offset: const Offset(0,8),
          )
        ],
      ),

      child: Row(
        children: [

          CircleAvatar(
            radius: 28,
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(
              icon,
              color: color,
            ),
          ),

          const SizedBox(width: 18),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: AppTextStyles.bodyMedium,
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: AppTextStyles.headingLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {

  const _QuickAction({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {

    return Container(

      height: 115,

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),

        boxShadow: [

          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 15,
            offset: const Offset(0,7),
          )
        ],
      ),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          Icon(
            icon,
            size: 34,
            color: AppColors.student,
          ),

          const SizedBox(height: 10),

          Text(
            title,
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}