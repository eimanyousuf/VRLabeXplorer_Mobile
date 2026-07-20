import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';

class StudentDashboardScreen extends StatefulWidget {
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
  State<StudentDashboardScreen> createState() {
    return _StudentDashboardScreenState();
  }
}

class _StudentDashboardScreenState
    extends State<StudentDashboardScreen> {
  final PracticalRepository _repository =
  PracticalRepository();

  Future<void> _refresh() async {
    setState(() {});
    await Future<void>.delayed(
      const Duration(milliseconds: 450),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<StudentPractical>>(
        stream: _repository.watchAssignedPracticals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting &&
              !snapshot.hasData) {
            return const _DashboardLoadingView();
          }

          if (snapshot.hasError) {
            return _DashboardErrorView(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final practicals = snapshot.data ?? const [];

          final pendingCount = practicals.where((item) {
            return item.isPending;
          }).length;

          final inProgressCount = practicals.where((item) {
            return item.isInProgress;
          }).length;

          final completedCount = practicals.where((item) {
            return item.isCompleted;
          }).length;

          final completionRate = practicals.isEmpty
              ? 0.0
              : completedCount / practicals.length;

          final continuePractical =
          _findContinuePractical(practicals);

          return Stack(
            children: [
              const Positioned.fill(
                child: _ScienceBackground(),
              ),
              RefreshIndicator(
                onRefresh: _refresh,
                child: CustomScrollView(
                  physics:
                  const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        18,
                        AppSpacing.screenPadding,
                        120,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _TopBar(
                            studentName:
                            _currentStudentName,
                            onProfileTap:
                            widget.onOpenProfile,
                          ),

                          const SizedBox(height: 22),

                          _HeroCard(
                            studentName:
                            _currentStudentName,
                            completionRate:
                            completionRate,
                            completedCount:
                            completedCount,
                            totalCount:
                            practicals.length,
                            onOpenLabs:
                            widget.onOpenLabs,
                          ),

                          const SizedBox(height: 26),

                          const _SectionTitle(
                            title: 'Your progress',
                            subtitle:
                            'A quick look at your laboratory activity',
                          ),

                          const SizedBox(height: 14),

                          _ProgressGrid(
                            assigned:
                            practicals.length,
                            pending: pendingCount,
                            inProgress:
                            inProgressCount,
                            completed:
                            completedCount,
                          ),

                          const SizedBox(height: 26),

                          const _SectionTitle(
                            title: 'Continue learning',
                            subtitle:
                            'Pick up where you left off',
                          ),

                          const SizedBox(height: 14),

                          _ContinueLabCard(
                            practical:
                            continuePractical,
                            onTap:
                            widget.onOpenLabs,
                          ),

                          const SizedBox(height: 26),

                          const _SectionTitle(
                            title: 'Quick access',
                            subtitle:
                            'Everything you need in one place',
                          ),

                          const SizedBox(height: 14),

                          _QuickActionsGrid(
                            onOpenLabs:
                            widget.onOpenLabs,
                            onOpenChatbot:
                            widget.onOpenChatbot,
                            onOpenProfile:
                            widget.onOpenProfile,
                          ),

                          const SizedBox(height: 26),

                          _AiAssistantBanner(
                            onTap:
                            widget.onOpenChatbot,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String get _currentStudentName {
    final user = FirebaseAuth.instance.currentUser;

    final displayName =
        user?.displayName?.trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName;
    }

    final email = user?.email?.trim() ?? '';

    if (email.isNotEmpty) {
      final rawName = email.split('@').first;

      return rawName
          .split(RegExp(r'[._-]'))
          .where((part) => part.isNotEmpty)
          .map(
            (part) =>
        '${part[0].toUpperCase()}${part.substring(1)}',
      )
          .join(' ');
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

class _ScienceBackground extends StatelessWidget {
  const _ScienceBackground();

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: isDark
          ? AppColors.darkBackground
          : AppColors.background,
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -65,
            child: _GlowCircle(
              size: 210,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.15 : 0.10,
            ),
          ),
          Positioned(
            top: 260,
            left: -90,
            child: _GlowCircle(
              size: 190,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.12 : 0.08,
            ),
          ),
          Positioned(
            bottom: 100,
            right: -70,
            child: _GlowCircle(
              size: 180,
              color: AppColors.scienceBlue,
              opacity: isDark ? 0.10 : 0.07,
            ),
          ),
          Positioned(
            top: 150,
            right: 24,
            child: Icon(
              Icons.science_outlined,
              size: 74,
              color: AppColors.sciencePurple
                  .withValues(alpha: 0.055),
            ),
          ),
          Positioned(
            top: 460,
            left: 20,
            child: Icon(
              Icons.biotech_outlined,
              size: 62,
              color: AppColors.scienceCyan
                  .withValues(alpha: 0.05),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(
          alpha: opacity,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.studentName,
    required this.onProfileTap,
  });

  final String studentName;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Text(
                _greeting,
                style: AppTextStyles.bodySmall.copyWith(
                  color:
                  theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                studentName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headingMedium
                    .copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius:
                BorderRadius.circular(18),
                border: Border.all(
                  color: theme.dividerColor,
                ),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String get _greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'GOOD MORNING';
    }

    if (hour < 17) {
      return 'GOOD AFTERNOON';
    }

    return 'GOOD EVENING';
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.studentName,
    required this.completionRate,
    required this.completedCount,
    required this.totalCount,
    required this.onOpenLabs,
  });

  final String studentName;
  final double completionRate;
  final int completedCount;
  final int totalCount;
  final VoidCallback onOpenLabs;

  @override
  Widget build(BuildContext context) {
    final percentage =
    (completionRate * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.studentGradient,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.24,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -24,
            child: Icon(
              Icons.science_rounded,
              size: 150,
              color: Colors.white.withValues(
                alpha: 0.08,
              ),
            ),
          ),
          Positioned(
            right: 48,
            bottom: -34,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: 88,
              color: Colors.white.withValues(
                alpha: 0.07,
              ),
            ),
          ),
          Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.14,
                  ),
                  borderRadius:
                  BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'LABEXPLORER STUDENT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              Text(
                'Ready to explore,\n$studentName?',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.displayMedium
                    .copyWith(
                  color: Colors.white,
                  height: 1.15,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Continue your experiments and build your practical skills.',
                style:
                AppTextStyles.bodyMedium.copyWith(
                  color: Colors.white.withValues(
                    alpha: 0.86,
                  ),
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 22),

              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius:
                      BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: completionRate,
                        minHeight: 8,
                        backgroundColor:
                        Colors.white.withValues(
                          alpha: 0.18,
                        ),
                        valueColor:
                        const AlwaysStoppedAnimation(
                          Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$percentage%',
                    style:
                    AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(
                '$completedCount of $totalCount practicals completed',
                style:
                AppTextStyles.bodySmall.copyWith(
                  color: Colors.white.withValues(
                    alpha: 0.76,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              FilledButton.icon(
                onPressed: onOpenLabs,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor:
                  AppColors.primaryDark,
                  minimumSize:
                  const Size(double.infinity, 50),
                ),
                icon: const Icon(
                  Icons.science_rounded,
                ),
                label: const Text(
                  'Explore Virtual Labs',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.headingSmall.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTextStyles.bodySmall.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ProgressGrid extends StatelessWidget {
  const _ProgressGrid({
    required this.assigned,
    required this.pending,
    required this.inProgress,
    required this.completed,
  });

  final int assigned;
  final int pending;
  final int inProgress;
  final int completed;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: _ProgressCard(
                title: 'Assigned',
                value: assigned,
                icon:
                Icons.assignment_outlined,
                color: AppColors.primary,
                softColor:
                AppColors.primaryLight,
              ),
            ),
            SizedBox(
              width: width,
              child: _ProgressCard(
                title: 'In progress',
                value: inProgress,
                icon: Icons
                    .play_circle_outline_rounded,
                color: AppColors.warning,
                softColor:
                AppColors.warningSoft,
              ),
            ),
            SizedBox(
              width: width,
              child: _ProgressCard(
                title: 'Pending',
                value: pending,
                icon: Icons.schedule_rounded,
                color: AppColors.info,
                softColor: AppColors.infoSoft,
              ),
            ),
            SizedBox(
              width: width,
              child: _ProgressCard(
                title: 'Completed',
                value: completed,
                icon:
                Icons.verified_outlined,
                color: AppColors.success,
                softColor:
                AppColors.successSoft,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.softColor,
  });

  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.dividerColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: isDark ? 0.16 : 0.035,
            ),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: isDark
                  ? color.withValues(alpha: 0.18)
                  : softColor,
              borderRadius:
              BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  style:
                  AppTextStyles.statMedium.copyWith(
                    color:
                    theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                  AppTextStyles.bodySmall.copyWith(
                    color: theme.colorScheme
                        .onSurfaceVariant,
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

class _ContinueLabCard extends StatelessWidget {
  const _ContinueLabCard({
    required this.practical,
    required this.onTap,
  });

  final StudentPractical? practical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (practical == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: theme.dividerColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius:
                BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.celebration_rounded,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'You are all caught up',
                    style:
                    AppTextStyles.headingSmall
                        .copyWith(
                      color:
                      theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'New assigned labs will appear here.',
                    style:
                    AppTextStyles.bodySmall.copyWith(
                      color: theme.colorScheme
                          .onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final subjectColor =
    _subjectColor(practical!.subject);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: subjectColor.withValues(
                alpha: 0.22,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: subjectColor.withValues(
                        alpha: 0.12,
                      ),
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                    child: Icon(
                      _subjectIcon(
                        practical!.subject,
                      ),
                      color: subjectColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          practical!.subject.isEmpty
                              ? 'Virtual laboratory'
                              : practical!.subject,
                          style:
                          AppTextStyles.labelMedium
                              .copyWith(
                            color: subjectColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          practical!
                              .practicalTitle,
                          maxLines: 2,
                          overflow:
                          TextOverflow.ellipsis,
                          style:
                          AppTextStyles.headingSmall
                              .copyWith(
                            color: theme
                                .colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _StatusPill(
                    label: practical!.status,
                    color: practical!.isInProgress
                        ? AppColors.warning
                        : AppColors.info,
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                    label: Text(
                      practical!.isInProgress
                          ? 'Continue'
                          : 'Open',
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

  Color _subjectColor(String subject) {
    switch (subject.trim().toLowerCase()) {
      case 'physics':
        return AppColors.physics;
      case 'chemistry':
        return AppColors.chemistry;
      case 'biology':
        return AppColors.biology;
      default:
        return AppColors.primary;
    }
  }

  IconData _subjectIcon(String subject) {
    switch (subject.trim().toLowerCase()) {
      case 'physics':
        return Icons.bolt_rounded;
      case 'chemistry':
        return Icons.science_rounded;
      case 'biology':
        return Icons.biotech_rounded;
      default:
        return Icons.view_in_ar_rounded;
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.onOpenLabs,
    required this.onOpenChatbot,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenLabs;
  final VoidCallback onOpenChatbot;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: _QuickActionCard(
                title: 'Virtual Labs',
                subtitle: 'Explore experiments',
                icon: Icons.science_rounded,
                color: AppColors.primary,
                onTap: onOpenLabs,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickActionCard(
                title: 'Ask AI',
                subtitle: 'Science assistance',
                icon:
                Icons.auto_awesome_rounded,
                color: AppColors.secondary,
                onTap: onOpenChatbot,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickActionCard(
                title: 'Lab Activity',
                subtitle: 'Track your progress',
                icon: Icons.insights_rounded,
                color: AppColors.info,
                onTap: onOpenLabs,
              ),
            ),
            SizedBox(
              width: width,
              child: _QuickActionCard(
                title: 'Profile',
                subtitle: 'Account settings',
                icon:
                Icons.person_rounded,
                color: AppColors.teacher,
                onTap: onOpenProfile,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: theme.dividerColor,
            ),
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: color.withValues(
                    alpha: 0.11,
                  ),
                  borderRadius:
                  BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                AppTextStyles.headingSmall.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                AppTextStyles.bodySmall.copyWith(
                  color: theme.colorScheme
                      .onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiAssistantBanner extends StatelessWidget {
  const _AiAssistantBanner({
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.secondary.withValues(
              alpha: 0.96,
            ),
            AppColors.primary,
          ],
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.16,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'Need help with a lab?',
                  style:
                  AppTextStyles.headingSmall.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ask the AI assistant about science concepts, safety, or procedures.',
                  style:
                  AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(
                      alpha: 0.82,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: onTap,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor:
              AppColors.primaryDark,
            ),
            icon: const Icon(
              Icons.arrow_forward_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _DashboardErrorView extends StatelessWidget {
  const _DashboardErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 58,
              color: AppColors.error,
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to load dashboard',
              style: AppTextStyles.headingMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}