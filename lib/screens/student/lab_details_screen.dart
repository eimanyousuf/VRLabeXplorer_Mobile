import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/practical_content.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';
import 'vr_lab_screen.dart';

class LabDetailsScreen extends StatefulWidget {
  const LabDetailsScreen({
    super.key,
    required this.practical,
  });

  final StudentPractical practical;

  @override
  State<LabDetailsScreen> createState() {
    return _LabDetailsScreenState();
  }
}

class _LabDetailsScreenState extends State<LabDetailsScreen> {
  final PracticalRepository _repository =
  PracticalRepository();

  late final Future<PracticalContent?> _contentFuture;

  bool _isLaunching = false;
  int? _expandedSection = 0;

  StudentPractical get practical => widget.practical;

  @override
  void initState() {
    super.initState();

    _contentFuture = _repository.loadContent(
      practical,
    );
  }

  Color get _subjectColor {
    switch (practical.subject.trim().toLowerCase()) {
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

  IconData get _subjectIcon {
    switch (practical.subject.trim().toLowerCase()) {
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

  Color get _statusColor {
    if (practical.isCompleted) {
      return AppColors.success;
    }

    if (practical.isInProgress) {
      return AppColors.warning;
    }

    return AppColors.info;
  }

  String get _launchButtonText {
    if (practical.isCompleted) {
      return 'Review Virtual Lab';
    }

    if (practical.isInProgress) {
      return 'Continue Virtual Lab';
    }

    return 'Start Virtual Lab';
  }

  IconData get _launchButtonIcon {
    if (practical.isCompleted) {
      return Icons.replay_rounded;
    }

    if (practical.isInProgress) {
      return Icons.play_circle_outline_rounded;
    }

    return Icons.view_in_ar_rounded;
  }

  Future<void> _launchVrPractical() async {
    if (_isLaunching) {
      return;
    }

    setState(() {
      _isLaunching = true;
    });

    try {
      if (practical.isPending) {
        await _repository.startPractical(
          practical,
        );
      }

      final scenario =
      await _repository.getVrScenario(
        practical,
      );

      if (!mounted) {
        return;
      }

      if (scenario == null) {
        _showMessage(
          'No active VR scenario is available for this practical.',
          isError: true,
        );
        return;
      }

      if (scenario.resolvedUrl.trim().isEmpty) {
        _showMessage(
          'The VR scenario link is missing.',
          isError: true,
        );
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VrLabScreen(
            practical: practical,
            scenario: scenario,
          ),
        ),
      );
    } on PracticalRepositoryException catch (error) {
      if (!mounted) {
        return;
      }

      _showMessage(
        error.message,
        isError: true,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showMessage(
        'Unable to launch this VR experiment. Please try again.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLaunching = false;
        });
      }
    }
  }

  void _showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
        isError ? AppColors.error : null,
      ),
    );
  }

  void _toggleSection(int index) {
    setState(() {
      _expandedSection =
      _expandedSection == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Practical Guide'),
      ),
      body: FutureBuilder<PracticalContent?>(
        future: _contentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const _LoadingView();
          }

          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
            );
          }

          final content = snapshot.data;

          if (content == null) {
            return _MissingContentView(
              practical: practical,
              subjectColor: _subjectColor,
              subjectIcon: _subjectIcon,
            );
          }

          return Stack(
            children: [
              Positioned.fill(
                child: _DetailsBackground(
                  subjectColor: _subjectColor,
                ),
              ),
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      8,
                      AppSpacing.screenPadding,
                      132,
                    ),
                    sliver: SliverList.list(
                      children: [
                        _LabHeader(
                          practical: practical,
                          content: content,
                          subjectColor: _subjectColor,
                          subjectIcon: _subjectIcon,
                          statusColor: _statusColor,
                        ),

                        const SizedBox(height: 20),

                        _PreparationCard(
                          practical: practical,
                          subjectColor: _subjectColor,
                        ),

                        const SizedBox(height: 24),

                        _SectionHeading(
                          title: 'Practical information',
                          subtitle:
                          'Tap a section to read the complete guide.',
                          color: _subjectColor,
                        ),

                        const SizedBox(height: 14),

                        ..._buildSections(content),

                        const SizedBox(height: 20),

                        _VrRequirementsCard(
                          subjectColor: _subjectColor,
                          isCompleted:
                          practical.isCompleted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _LaunchBar(
        subjectColor: _subjectColor,
        buttonText: _launchButtonText,
        buttonIcon: _launchButtonIcon,
        isLaunching: _isLaunching,
        onLaunch: _launchVrPractical,
      ),
    );
  }

  List<Widget> _buildSections(
      PracticalContent content,
      ) {
    final sections = <_SectionData>[];

    if (content.theory.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Theory',
          subtitle: 'Understand the scientific concept',
          icon: Icons.menu_book_rounded,
          color: _subjectColor,
          child: _ParagraphContent(
            text: content.theory,
          ),
        ),
      );
    }

    if (content.objectives.isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Learning Objectives',
          subtitle: 'What you will learn',
          icon: Icons.track_changes_rounded,
          color: AppColors.primary,
          child: _BulletContent(
            items: content.objectives,
            icon:
            Icons.check_circle_outline_rounded,
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (content.apparatus.isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Apparatus',
          subtitle: 'Equipment required',
          icon: Icons.science_outlined,
          color: _subjectColor,
          child: _BulletContent(
            items: content.apparatus,
            icon: Icons.circle,
            color: _subjectColor,
          ),
        ),
      );
    }

    if (content.procedure.isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Procedure',
          subtitle: 'Follow each step carefully',
          icon:
          Icons.format_list_numbered_rounded,
          color: AppColors.info,
          child: _NumberedContent(
            items: content.procedure,
            color: AppColors.info,
          ),
        ),
      );
    }

    if (content.precautions.isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Safety Precautions',
          subtitle: 'Important instructions',
          icon:
          Icons.health_and_safety_outlined,
          color: AppColors.warning,
          child: _BulletContent(
            items: content.precautions,
            icon: Icons.warning_amber_rounded,
            color: AppColors.warning,
          ),
        ),
      );
    }

    if (content.observations.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Observations',
          subtitle: 'What you should notice',
          icon: Icons.visibility_outlined,
          color: AppColors.info,
          child: _ParagraphContent(
            text: content.observations,
          ),
        ),
      );
    }

    if (content.result.trim().isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Expected Result',
          subtitle: 'Final practical outcome',
          icon: Icons.fact_check_outlined,
          color: AppColors.success,
          child: _ParagraphContent(
            text: content.result,
          ),
        ),
      );
    }

    if (content.vivaQuestions.isNotEmpty) {
      sections.add(
        _SectionData(
          title: 'Viva Questions',
          subtitle: 'Prepare for assessment',
          icon:
          Icons.question_answer_outlined,
          color: AppColors.secondary,
          child: _VivaQuestionsContent(
            questions: content.vivaQuestions,
          ),
        ),
      );
    }

    return List.generate(
      sections.length,
          (index) {
        final section = sections[index];

        return Padding(
          padding: EdgeInsets.only(
            bottom:
            index == sections.length - 1
                ? 0
                : 12,
          ),
          child: _ExpandableSection(
            title: section.title,
            subtitle: section.subtitle,
            icon: section.icon,
            color: section.color,
            isExpanded:
            _expandedSection == index,
            onTap: () => _toggleSection(index),
            child: section.child,
          ),
        );
      },
    );
  }
}

class _SectionData {
  const _SectionData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget child;
}

class _DetailsBackground extends StatelessWidget {
  const _DetailsBackground({
    required this.subjectColor,
  });

  final Color subjectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -80,
            child: _GlowCircle(
              size: 220,
              color: subjectColor,
              opacity: isDark ? 0.13 : 0.07,
            ),
          ),
          Positioned(
            top: 380,
            left: -90,
            child: _GlowCircle(
              size: 190,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.10 : 0.05,
            ),
          ),
          Positioned(
            bottom: 80,
            right: -70,
            child: _GlowCircle(
              size: 170,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.10 : 0.05,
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

class _LabHeader extends StatelessWidget {
  const _LabHeader({
    required this.practical,
    required this.content,
    required this.subjectColor,
    required this.subjectIcon,
    required this.statusColor,
  });

  final StudentPractical practical;
  final PracticalContent content;
  final Color subjectColor;
  final IconData subjectIcon;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final displayedTitle =
    content.title.trim().isNotEmpty
        ? content.title
        : practical.practicalTitle;

    final displayedSubject =
    content.subject.trim().isNotEmpty
        ? content.subject
        : practical.subject;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            subjectColor,
            AppColors.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: subjectColor.withValues(
              alpha: 0.25,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            bottom: -28,
            child: Icon(
              subjectIcon,
              size: 150,
              color: Colors.white.withValues(
                alpha: 0.08,
              ),
            ),
          ),
          Positioned(
            right: 50,
            top: -25,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: 90,
              color: Colors.white.withValues(
                alpha: 0.06,
              ),
            ),
          ),
          Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: 0.18,
                      ),
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                    child: Icon(
                      subjectIcon,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),

                  const Spacer(),

                  Container(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                    child: Text(
                      practical.status,
                      style:
                      AppTextStyles.labelSmall
                          .copyWith(
                        color: statusColor,
                        fontWeight:
                        FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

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
                  BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      subjectIcon,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      displayedSubject.isEmpty
                          ? 'Virtual Laboratory'
                          : displayedSubject,
                      style:
                      AppTextStyles.labelMedium
                          .copyWith(
                        color: Colors.white,
                        fontWeight:
                        FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Text(
                displayedTitle,
                style:
                AppTextStyles.headingLarge.copyWith(
                  color: Colors.white,
                  height: 1.2,
                ),
              ),

              if (content.practicalNumber > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Practical ${content.practicalNumber}',
                  style:
                  AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(
                      alpha: 0.80,
                    ),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 20),

              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  _HeaderMetaPill(
                    icon: Icons.grade_outlined,
                    text:
                    '${practical.totalMarks} marks',
                  ),
                  if (practical.dueDate.isNotEmpty)
                    _HeaderMetaPill(
                      icon: Icons.event_outlined,
                      text: practical.dueDate,
                    ),
                  if (practical.marksObtained != null)
                    _HeaderMetaPill(
                      icon: Icons
                          .workspace_premium_outlined,
                      text:
                      '${practical.marksObtained}/${practical.totalMarks}',
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderMetaPill extends StatelessWidget {
  const _HeaderMetaPill({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.14,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 17,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style:
            AppTextStyles.bodySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreparationCard extends StatelessWidget {
  const _PreparationCard({
    required this.practical,
    required this.subjectColor,
  });

  final StudentPractical practical;
  final Color subjectColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final progress = practical.isCompleted
        ? 1.0
        : practical.isInProgress
        ? 0.55
        : 0.15;

    final percentage = (progress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: subjectColor.withValues(
            alpha: 0.18,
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: subjectColor.withValues(
                    alpha: 0.11,
                  ),
                  borderRadius:
                  BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.route_rounded,
                  color: subjectColor,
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
                      'Practical journey',
                      style:
                      AppTextStyles.headingSmall
                          .copyWith(
                        color:
                        theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      practical.isCompleted
                          ? 'Practical completed'
                          : practical.isInProgress
                          ? 'Experiment in progress'
                          : 'Prepare before starting',
                      style:
                      AppTextStyles.bodySmall
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                '$percentage%',
                style:
                AppTextStyles.labelLarge.copyWith(
                  color: subjectColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          ClipRRect(
            borderRadius:
            BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor:
              subjectColor.withValues(
                alpha: 0.10,
              ),
              valueColor:
              AlwaysStoppedAnimation<Color>(
                subjectColor,
              ),
            ),
          ),

          const SizedBox(height: 14),

          const Row(
            children: [
              Expanded(
                child: _JourneyStep(
                  icon: Icons.menu_book_rounded,
                  label: 'Prepare',
                  isActive: true,
                ),
              ),
              Expanded(
                child: _JourneyStep(
                  icon: Icons.view_in_ar_rounded,
                  label: 'Perform',
                  isActive: false,
                ),
              ),
              Expanded(
                child: _JourneyStep(
                  icon: Icons.verified_rounded,
                  label: 'Complete',
                  isActive: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  final IconData icon;
  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          size: 20,
          color: isActive
              ? AppColors.primary
              : AppColors.textLight,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style:
          AppTextStyles.labelSmall.copyWith(
            color: isActive
                ? AppColors.primary
                : AppColors.textLight,
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Container(
          width: 4,
          height: 42,
          decoration: BoxDecoration(
            color: color,
            borderRadius:
            BorderRadius.circular(10),
          ),
        ),

        const SizedBox(width: 11),

        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                AppTextStyles.headingSmall
                    .copyWith(
                  color:
                  theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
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
    );
  }
}

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.isExpanded,
    required this.onTap,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isExpanded;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isExpanded
              ? color.withValues(alpha: 0.35)
              : theme.dividerColor,
          width: isExpanded ? 1.3 : 1,
        ),
        boxShadow: [
          if (isExpanded)
            BoxShadow(
              color: color.withValues(
                alpha: isDark ? 0.12 : 0.08,
              ),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 220,
                      ),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: color.withValues(
                          alpha: isExpanded
                              ? 0.16
                              : 0.09,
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

                    const SizedBox(width: 13),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles
                                .headingSmall
                                .copyWith(
                              color: theme
                                  .colorScheme.onSurface,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: AppTextStyles
                                .bodySmall
                                .copyWith(
                              color: theme.colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(
                        milliseconds: 220,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          AnimatedCrossFade(
            duration: const Duration(milliseconds: 260),
            firstCurve: Curves.easeOut,
            secondCurve: Curves.easeOut,
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(
              width: double.infinity,
            ),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                0,
                16,
                18,
              ),
              child: Column(
                children: [
                  Divider(
                    color: color.withValues(
                      alpha: 0.15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  child,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParagraphContent extends StatelessWidget {
  const _ParagraphContent({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style:
        AppTextStyles.bodyMedium.copyWith(
          color: theme.colorScheme.onSurface,
          height: 1.6,
        ),
      ),
    );
  }
}

class _BulletContent extends StatelessWidget {
  const _BulletContent({
    required this.items,
    required this.icon,
    required this.color,
  });

  final List<String> items;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        items.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom:
              index == items.length - 1 ? 0 : 12,
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                  const EdgeInsets.only(top: 2),
                  child: Icon(
                    icon,
                    size: icon == Icons.circle
                        ? 9
                        : 20,
                    color: color,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    items[index],
                    style:
                    AppTextStyles.bodyMedium.copyWith(
                      color:
                      theme.colorScheme.onSurface,
                      height: 1.5,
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

class _NumberedContent extends StatelessWidget {
  const _NumberedContent({
    required this.items,
    required this.color,
  });

  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        items.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom:
              index == items.length - 1 ? 0 : 14,
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(
                      alpha: 0.12,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style:
                    AppTextStyles.labelMedium.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[index],
                    style:
                    AppTextStyles.bodyMedium.copyWith(
                      color:
                      theme.colorScheme.onSurface,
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

class _VivaQuestionsContent extends StatefulWidget {
  const _VivaQuestionsContent({
    required this.questions,
  });

  final List<VivaQuestion> questions;

  @override
  State<_VivaQuestionsContent> createState() {
    return _VivaQuestionsContentState();
  }
}

class _VivaQuestionsContentState
    extends State<_VivaQuestionsContent> {
  final Set<int> _openedAnswers = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: List.generate(
        widget.questions.length,
            (index) {
          final question = widget.questions[index];

          final isOpened =
          _openedAnswers.contains(index);

          return Container(
            margin: EdgeInsets.only(
              bottom:
              index == widget.questions.length - 1
                  ? 0
                  : 10,
            ),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? AppColors.darkSurfaceSoft
                  : AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.dividerColor,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isOpened) {
                      _openedAnswers.remove(index);
                    } else {
                      _openedAnswers.add(index);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 27,
                            height: 27,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.secondary
                                  .withValues(
                                alpha: 0.12,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${index + 1}',
                              style: AppTextStyles
                                  .labelSmall
                                  .copyWith(
                                color:
                                AppColors.secondary,
                                fontWeight:
                                FontWeight.w800,
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              question.question,
                              style: AppTextStyles
                                  .bodyMedium
                                  .copyWith(
                                color: theme.colorScheme
                                    .onSurface,
                                fontWeight:
                                FontWeight.w600,
                              ),
                            ),
                          ),

                          Icon(
                            isOpened
                                ? Icons
                                .visibility_off_outlined
                                : Icons
                                .visibility_outlined,
                            color: AppColors.secondary,
                            size: 21,
                          ),
                        ],
                      ),

                      if (isOpened) ...[
                        const SizedBox(height: 12),
                        Padding(
                          padding:
                          const EdgeInsets.only(
                            left: 37,
                          ),
                          child: Container(
                            width: double.infinity,
                            padding:
                            const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.secondary
                                  .withValues(
                                alpha: 0.07,
                              ),
                              borderRadius:
                              BorderRadius.circular(
                                13,
                              ),
                            ),
                            child: Text(
                              question.answer,
                              style: AppTextStyles
                                  .bodyMedium
                                  .copyWith(
                                color: theme.colorScheme
                                    .onSurface,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VrRequirementsCard extends StatelessWidget {
  const _VrRequirementsCard({
    required this.subjectColor,
    required this.isCompleted,
  });

  final Color subjectColor;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final requirements = [
      'Use a stable internet connection',
      'Rotate the device to landscape mode',
      'Perform every required experiment step',
      'Completion unlocks only after the lab finishes',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            subjectColor.withValues(
              alpha: 0.12,
            ),
            AppColors.secondary.withValues(
              alpha: 0.07,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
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
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: subjectColor.withValues(
                    alpha: 0.13,
                  ),
                  borderRadius:
                  BorderRadius.circular(15),
                ),
                child: Icon(
                  isCompleted
                      ? Icons.verified_rounded
                      : Icons.view_in_ar_rounded,
                  color: isCompleted
                      ? AppColors.success
                      : subjectColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCompleted
                          ? 'Practical completed'
                          : 'Before you start',
                      style:
                      AppTextStyles.headingSmall
                          .copyWith(
                        color:
                        theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isCompleted
                          ? 'You may reopen the laboratory for review.'
                          : 'For the best virtual laboratory experience',
                      style:
                      AppTextStyles.bodySmall
                          .copyWith(
                        color: theme.colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (!isCompleted) ...[
            const SizedBox(height: 16),
            ...List.generate(
              requirements.length,
                  (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index ==
                        requirements.length - 1
                        ? 0
                        : 9,
                  ),
                  child: Row(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: subjectColor,
                        size: 19,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          requirements[index],
                          style: AppTextStyles
                              .bodySmall
                              .copyWith(
                            color: theme.colorScheme
                                .onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _LaunchBar extends StatelessWidget {
  const _LaunchBar({
    required this.subjectColor,
    required this.buttonText,
    required this.buttonIcon,
    required this.isLaunching,
    required this.onLaunch,
  });

  final Color subjectColor;
  final String buttonText;
  final IconData buttonIcon;
  final bool isLaunching;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          11,
          AppSpacing.screenPadding,
          13,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.dividerColor,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: theme.brightness ==
                    Brightness.dark
                    ? 0.22
                    : 0.08,
              ),
              blurRadius: 22,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                subjectColor,
                AppColors.secondary,
              ],
            ),
            borderRadius: BorderRadius.circular(19),
            boxShadow: [
              BoxShadow(
                color: subjectColor.withValues(
                  alpha: 0.26,
                ),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed:
            isLaunching ? null : onLaunch,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius:
                BorderRadius.circular(19),
              ),
            ),
            icon: isLaunching
                ? const SizedBox(
              width: 20,
              height: 20,
              child:
              CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.2,
              ),
            )
                : Icon(
              buttonIcon,
              color: Colors.white,
            ),
            label: Text(
              isLaunching
                  ? 'Opening Virtual Lab...'
                  : buttonText,
              style: AppTextStyles.button,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _MissingContentView extends StatelessWidget {
  const _MissingContentView({
    required this.practical,
    required this.subjectColor,
    required this.subjectIcon,
  });

  final StudentPractical practical;
  final Color subjectColor;
  final IconData subjectIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: subjectColor.withValues(
                  alpha: 0.11,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                subjectIcon,
                size: 50,
                color: subjectColor,
              ),
            ),

            const SizedBox(height: 22),

            Text(
              'Practical guide unavailable',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.headingMedium.copyWith(
                color:
                theme.colorScheme.onSurface,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'The written guide for ${practical.practicalTitle} could not be matched. You may still open the assigned virtual lab.',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme
                    .onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              size: 60,
              color: AppColors.error,
            ),

            const SizedBox(height: 18),

            Text(
              'Unable to load practical',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.headingMedium.copyWith(
                color:
                theme.colorScheme.onSurface,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,
              textAlign: TextAlign.center,
              style:
              AppTextStyles.bodyMedium.copyWith(
                color: theme.colorScheme
                    .onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}