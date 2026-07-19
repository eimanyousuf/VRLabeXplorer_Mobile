import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({
    super.key,
    required this.onOpenLabs,
    required this.onOpenChatbot,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenLabs;
  final VoidCallback onOpenChatbot;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final repository = PracticalRepository();

    return SafeArea(
      child: StreamBuilder<List<StudentPractical>>(
        stream: repository.watchAssignedPracticals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return _DashboardErrorView(
              message: snapshot.error.toString(),
            );
          }

          final practicals = snapshot.data ?? [];

          final pendingCount = practicals.where((practical) {
            return practical.isPending;
          }).length;

          final inProgressCount = practicals.where((practical) {
            return practical.isInProgress;
          }).length;

          final completedCount = practicals.where((practical) {
            return practical.isCompleted;
          }).length;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              110,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DashboardHeader(
                  studentName: _currentStudentName,
                ),

                const SizedBox(height: 28),

                const Text(
                  'Your Progress',
                  style: AppTextStyles.headingMedium,
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Assigned',
                        value: practicals.length.toString(),
                        icon: Icons.assignment_outlined,
                        color: AppColors.student,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'Completed',
                        value: completedCount.toString(),
                        icon: Icons.check_circle_outline_rounded,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'Pending',
                        value: pendingCount.toString(),
                        icon: Icons.schedule_rounded,
                        color: AppColors.info,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'In Progress',
                        value: inProgressCount.toString(),
                        icon: Icons.play_circle_outline_rounded,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                _ContinueLearningCard(
                  practical: _findContinuePractical(practicals),
                  onTap: onOpenLabs,
                ),

                const SizedBox(height: 30),

                const Text(
                  'Quick Actions',
                  style: AppTextStyles.headingMedium,
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.science_rounded,
                        title: 'Virtual Labs',
                        subtitle: 'View assigned experiments',
                        color: AppColors.student,
                        onTap: onOpenLabs,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.smart_toy_rounded,
                        title: 'Ask AI',
                        subtitle: 'Get instant lab assistance',
                        color: AppColors.physics,
                        onTap: onOpenChatbot,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.history_rounded,
                        title: 'Lab Activity',
                        subtitle: 'Review your recent work',
                        color: AppColors.chemistry,
                        onTap: onOpenLabs,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _QuickAction(
                        icon: Icons.person_rounded,
                        title: 'Profile',
                        subtitle: 'Account and settings',
                        color: AppColors.teacher,
                        onTap: onOpenProfile,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String get _currentStudentName {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName;
    }

    final email = user?.email?.trim() ?? '';

    if (email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'Student';
  }

  StudentPractical? _findContinuePractical(
      List<StudentPractical> practicals,
      ) {
    for (final practical in practicals) {
      if (practical.isInProgress) {
        return practical;
      }
    }

    for (final practical in practicals) {
      if (practical.isPending) {
        return practical;
      }
    }

    return null;
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.studentName,
  });

  final String studentName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryDark,
            AppColors.student,
          ],
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusExtraLarge,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.student.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  studentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingLarge.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ready for your next virtual experiment?',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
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
        height: 132,
        padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        border: Border.all(
          color: AppColors.border,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: AppTextStyles.headingLarge,
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ContinueLearningCard extends StatelessWidget {
  const _ContinueLearningCard({
    required this.practical,
    required this.onTap,
  });

  final StudentPractical? practical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPractical = practical != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Continue Learning',
            style: AppTextStyles.headingSmall,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.student.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.science_rounded,
                  color: AppColors.student,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPractical
                          ? practical!.practicalTitle
                          : 'No pending practicals',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      hasPractical
                          ? practical!.status
                          : 'You are all caught up.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasPractical) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onTap,
                icon: const Icon(
                  Icons.play_arrow_rounded,
                ),
                label: Text(
                  practical!.isInProgress
                      ? 'Continue Lab'
                      : 'Open Lab',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(
        AppSpacing.radiusLarge,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        child: Container(
          height: 160,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              AppSpacing.radiusLarge,
            ),
            border: Border.all(
              color: AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 25,
                ),
              ),
              const Spacer(),
              Text(
                title,
                style: AppTextStyles.headingSmall,
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardErrorView extends StatelessWidget {
  const _DashboardErrorView({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load dashboard',
              style: AppTextStyles.headingMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}