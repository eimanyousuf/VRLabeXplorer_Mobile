import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';
import 'lab_details_screen.dart';

class StudentLabsScreen extends StatefulWidget {
  const StudentLabsScreen({super.key});

  @override
  State<StudentLabsScreen> createState() {
    return _StudentLabsScreenState();
  }
}

class _StudentLabsScreenState extends State<StudentLabsScreen> {
  final PracticalRepository _repository =
  PracticalRepository();

  final TextEditingController _searchController =
  TextEditingController();

  final List<String> _subjects = const [
    'All',
    'Physics',
    'Chemistry',
    'Biology',
  ];

  String _selectedSubject = 'All';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StudentPractical> _filterPracticals(
      List<StudentPractical> practicals,
      ) {
    final query = _searchQuery.trim().toLowerCase();

    return practicals.where((practical) {
      final subject =
      practical.subject.trim().toLowerCase();

      final title =
      practical.practicalTitle.trim().toLowerCase();

      final status =
      practical.status.trim().toLowerCase();

      final matchesSubject =
          _selectedSubject == 'All' ||
              subject ==
                  _selectedSubject.toLowerCase();

      final matchesSearch =
          query.isEmpty ||
              title.contains(query) ||
              subject.contains(query) ||
              status.contains(query);

      return matchesSubject && matchesSearch;
    }).toList();
  }

  Future<void> _openPractical(
      StudentPractical practical,
      ) async {
    try {
      if (practical.isPending) {
        await _repository.startPractical(
          practical,
        );
      }

      if (!mounted) {
        return;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LabDetailsScreen(
            practical: practical,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _openDetails(
      StudentPractical practical,
      ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LabDetailsScreen(
          practical: practical,
        ),
      ),
    );
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _searchQuery = '';
      _selectedSubject = 'All';
    });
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
            return const _LabsLoadingView();
          }

          if (snapshot.hasError) {
            return _LabsErrorView(
              message: snapshot.error.toString(),
            );
          }

          final practicals =
              snapshot.data ?? const [];

          final filteredPracticals =
          _filterPracticals(practicals);

          final pendingCount =
              practicals.where((item) {
                return item.isPending;
              }).length;

          final inProgressCount =
              practicals.where((item) {
                return item.isInProgress;
              }).length;

          final completedCount =
              practicals.where((item) {
                return item.isCompleted;
              }).length;

          return Stack(
            children: [
              const Positioned.fill(
                child: _LabsBackground(),
              ),
              CustomScrollView(
                physics:
                const BouncingScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding:
                    const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      18,
                      AppSpacing.screenPadding,
                      14,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          const _LabsHeader(),

                          const SizedBox(height: 22),

                          _LabsOverviewCard(
                            total: practicals.length,
                            pending: pendingCount,
                            inProgress:
                            inProgressCount,
                            completed:
                            completedCount,
                          ),

                          const SizedBox(height: 20),

                          _SearchField(
                            controller:
                            _searchController,
                            onChanged: (value) {
                              setState(() {
                                _searchQuery = value;
                              });
                            },
                            onClear: () {
                              _searchController
                                  .clear();

                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          ),

                          const SizedBox(height: 18),

                          _SubjectFilters(
                            subjects: _subjects,
                            selectedSubject:
                            _selectedSubject,
                            onSelected: (subject) {
                              setState(() {
                                _selectedSubject =
                                    subject;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (filteredPracticals.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyLabsView(
                        hasAnyLabs:
                        practicals.isNotEmpty,
                        hasFilters:
                        _selectedSubject != 'All' ||
                            _searchQuery
                                .trim()
                                .isNotEmpty,
                        onClearFilters:
                        _clearFilters,
                      ),
                    )
                  else
                    SliverPadding(
                      padding:
                      const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        8,
                        AppSpacing.screenPadding,
                        125,
                      ),
                      sliver: SliverList.separated(
                        itemCount:
                        filteredPracticals.length,
                        separatorBuilder:
                            (_, _) {
                          return const SizedBox(
                            height: 16,
                          );
                        },
                        itemBuilder:
                            (context, index) {
                          final practical =
                          filteredPracticals[
                          index];

                          return _ModernLabCard(
                            practical: practical,
                            onOpen: () {
                              _openDetails(
                                practical,
                              );
                            },
                            onPrimaryAction: () {
                              _openPractical(
                                practical,
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LabsBackground extends StatelessWidget {
  const _LabsBackground();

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
            top: -90,
            left: -70,
            child: _DecorativeCircle(
              size: 200,
              color: AppColors.scienceCyan,
              opacity: isDark ? 0.12 : 0.07,
            ),
          ),
          Positioned(
            top: 240,
            right: -95,
            child: _DecorativeCircle(
              size: 220,
              color: AppColors.sciencePurple,
              opacity: isDark ? 0.13 : 0.08,
            ),
          ),
          Positioned(
            bottom: 90,
            left: -80,
            child: _DecorativeCircle(
              size: 180,
              color: AppColors.scienceBlue,
              opacity: isDark ? 0.10 : 0.06,
            ),
          ),
          Positioned(
            top: 120,
            right: 24,
            child: Icon(
              Icons.biotech_outlined,
              size: 70,
              color: AppColors.sciencePurple
                  .withValues(alpha: 0.045),
            ),
          ),
          Positioned(
            top: 410,
            left: 18,
            child: Icon(
              Icons.science_outlined,
              size: 66,
              color: AppColors.scienceCyan
                  .withValues(alpha: 0.045),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({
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

class _LabsHeader extends StatelessWidget {
  const _LabsHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Text(
                'Virtual Labs',
                style:
                AppTextStyles.headingLarge
                    .copyWith(
                  color:
                  theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Explore, perform and complete your assigned experiments.',
                style:
                AppTextStyles.bodyMedium
                    .copyWith(
                  color: theme.colorScheme
                      .onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppColors.primary,
                AppColors.secondary,
              ],
            ),
            borderRadius:
            BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary
                    .withValues(alpha: 0.24),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: const Icon(
            Icons.science_rounded,
            color: Colors.white,
            size: 29,
          ),
        ),
      ],
    );
  }
}

class _LabsOverviewCard extends StatelessWidget {
  const _LabsOverviewCard({
    required this.total,
    required this.pending,
    required this.inProgress,
    required this.completed,
  });

  final int total;
  final int pending;
  final int inProgress;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final completionRate = total == 0
        ? 0.0
        : completed / total;

    final percentage =
    (completionRate * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.studentGradient,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(
              alpha: 0.22,
            ),
            blurRadius: 26,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -30,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: 130,
              color: Colors.white.withValues(
                alpha: 0.07,
              ),
            ),
          ),
          Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Laboratory progress',
                      style: AppTextStyles
                          .headingSmall
                          .copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white
                          .withValues(alpha: 0.14),
                      borderRadius:
                      BorderRadius.circular(18),
                    ),
                    child: Text(
                      '$percentage%',
                      style: AppTextStyles
                          .labelMedium
                          .copyWith(
                        color: Colors.white,
                        fontWeight:
                        FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              ClipRRect(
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

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: _OverviewStat(
                      label: 'Total',
                      value: total,
                    ),
                  ),
                  Expanded(
                    child: _OverviewStat(
                      label: 'Pending',
                      value: pending,
                    ),
                  ),
                  Expanded(
                    child: _OverviewStat(
                      label: 'Active',
                      value: inProgress,
                    ),
                  ),
                  Expanded(
                    child: _OverviewStat(
                      label: 'Done',
                      value: completed,
                    ),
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

class _OverviewStat extends StatelessWidget {
  const _OverviewStat({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value.toString(),
          style:
          AppTextStyles.statMedium.copyWith(
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style:
          AppTextStyles.labelSmall.copyWith(
            color: Colors.white.withValues(
              alpha: 0.72,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<
        TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction:
          TextInputAction.search,
          decoration: InputDecoration(
            hintText:
            'Search practicals or subjects',
            prefixIcon: const Icon(
              Icons.search_rounded,
            ),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
              tooltip: 'Clear',
              onPressed: onClear,
              icon: const Icon(
                Icons.close_rounded,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SubjectFilters extends StatelessWidget {
  const _SubjectFilters({
    required this.subjects,
    required this.selectedSubject,
    required this.onSelected,
  });

  final List<String> subjects;
  final String selectedSubject;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: subjects.length,
        separatorBuilder: (_, _) {
          return const SizedBox(width: 9);
        },
        itemBuilder: (context, index) {
          final subject = subjects[index];

          final isSelected =
              subject == selectedSubject;

          final subjectColor =
          _colorForSubject(subject);

          return FilterChip(
            selected: isSelected,
            showCheckmark: false,
            avatar: Icon(
              _iconForSubject(subject),
              size: 18,
              color: isSelected
                  ? subjectColor
                  : AppColors.textSecondary,
            ),
            label: Text(subject),
            onSelected: (_) {
              onSelected(subject);
            },
            selectedColor:
            subjectColor.withValues(
              alpha: 0.12,
            ),
            side: BorderSide(
              color: isSelected
                  ? subjectColor.withValues(
                alpha: 0.44,
              )
                  : Theme.of(context)
                  .dividerColor,
            ),
            labelStyle:
            AppTextStyles.labelMedium
                .copyWith(
              color: isSelected
                  ? subjectColor
                  : Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant,
              fontWeight: isSelected
                  ? FontWeight.w700
                  : FontWeight.w600,
            ),
          );
        },
      ),
    );
  }

  Color _colorForSubject(String subject) {
    switch (subject.toLowerCase()) {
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

  IconData _iconForSubject(String subject) {
    switch (subject.toLowerCase()) {
      case 'physics':
        return Icons.bolt_rounded;
      case 'chemistry':
        return Icons.science_rounded;
      case 'biology':
        return Icons.biotech_rounded;
      default:
        return Icons.grid_view_rounded;
    }
  }
}

class _ModernLabCard extends StatelessWidget {
  const _ModernLabCard({
    required this.practical,
    required this.onOpen,
    required this.onPrimaryAction,
  });

  final StudentPractical practical;
  final VoidCallback onOpen;
  final VoidCallback onPrimaryAction;

  Color get _subjectColor {
    switch (practical.subject
        .trim()
        .toLowerCase()) {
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
    switch (practical.subject
        .trim()
        .toLowerCase()) {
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

  String get _actionLabel {
    if (practical.isCompleted) {
      return 'Review Lab';
    }

    if (practical.isInProgress) {
      return 'Continue Lab';
    }

    return 'Start Lab';
  }

  IconData get _actionIcon {
    if (practical.isCompleted) {
      return Icons.replay_rounded;
    }

    if (practical.isInProgress) {
      return Icons.play_circle_rounded;
    }

    return Icons.play_arrow_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark =
        theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius:
        BorderRadius.circular(26),
        child: Ink(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius:
            BorderRadius.circular(26),
            border: Border.all(
              color: _subjectColor.withValues(
                alpha: isDark ? 0.28 : 0.18,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: isDark
                      ? 0.18
                      : 0.045,
                ),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _subjectColor.withValues(
                        alpha:
                        isDark ? 0.20 : 0.10,
                      ),
                      _subjectColor.withValues(
                        alpha:
                        isDark ? 0.08 : 0.025,
                      ),
                    ],
                  ),
                  borderRadius:
                  const BorderRadius.vertical(
                    top: Radius.circular(25),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -14,
                      bottom: -24,
                      child: Icon(
                        _subjectIcon,
                        size: 96,
                        color: _subjectColor
                            .withValues(alpha: 0.07),
                      ),
                    ),
                    Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: _subjectColor
                                .withValues(
                              alpha: 0.14,
                            ),
                            borderRadius:
                            BorderRadius.circular(
                              18,
                            ),
                          ),
                          child: Icon(
                            _subjectIcon,
                            color: _subjectColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                            children: [
                              Text(
                                practical.subject
                                    .trim()
                                    .isEmpty
                                    ? 'Virtual laboratory'
                                    : practical
                                    .subject,
                                style: AppTextStyles
                                    .labelMedium
                                    .copyWith(
                                  color:
                                  _subjectColor,
                                  fontWeight:
                                  FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                practical
                                    .practicalTitle,
                                maxLines: 2,
                                overflow:
                                TextOverflow
                                    .ellipsis,
                                style: AppTextStyles
                                    .headingSmall
                                    .copyWith(
                                  color: theme
                                      .colorScheme
                                      .onSurface,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusBadge(
                          text: practical.status,
                          color: _statusColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  16,
                  18,
                  18,
                ),
                child: Column(
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      children: [
                        _LabMetaItem(
                          icon:
                          Icons.grade_outlined,
                          text:
                          '${practical.totalMarks} marks',
                        ),
                        if (practical
                            .dueDate.isNotEmpty)
                          _LabMetaItem(
                            icon:
                            Icons.event_outlined,
                            text:
                            practical.dueDate,
                          ),
                        if (practical
                            .marksObtained !=
                            null)
                          _LabMetaItem(
                            icon: Icons
                                .workspace_premium_outlined,
                            text:
                            '${practical.marksObtained}/${practical.totalMarks}',
                            color:
                            AppColors.success,
                          ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onOpen,
                            icon: const Icon(
                              Icons
                                  .description_outlined,
                              size: 19,
                            ),
                            label: const Text(
                              'Details',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child:
                          FilledButton.icon(
                            onPressed:
                            onPrimaryAction,
                            style:
                            FilledButton.styleFrom(
                              backgroundColor:
                              _subjectColor,
                            ),
                            icon: Icon(
                              _actionIcon,
                              color: Colors.white,
                              size: 20,
                            ),
                            label: Text(
                              _actionLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style:
        AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LabMetaItem extends StatelessWidget {
  const _LabMetaItem({
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ??
            Theme.of(context)
                .colorScheme
                .onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: effectiveColor,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style:
          AppTextStyles.bodySmall.copyWith(
            color: effectiveColor,
          ),
        ),
      ],
    );
  }
}

class _EmptyLabsView extends StatelessWidget {
  const _EmptyLabsView({
    required this.hasAnyLabs,
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasAnyLabs;
  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final filtered =
        hasAnyLabs && hasFilters;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          20,
          AppSpacing.screenPadding,
          120,
        ),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary
                        .withValues(alpha: 0.14),
                    AppColors.secondary
                        .withValues(alpha: 0.10),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                filtered
                    ? Icons.search_off_rounded
                    : Icons.science_outlined,
                size: 50,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              filtered
                  ? 'No matching practicals'
                  : 'No labs assigned yet',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.headingMedium
                  .copyWith(
                color:
                theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              filtered
                  ? 'Try another keyword or reset the subject filters.'
                  : 'Your teacher-assigned virtual labs will appear here.',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.bodyMedium
                  .copyWith(
                color: theme.colorScheme
                    .onSurfaceVariant,
              ),
            ),
            if (filtered) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onClearFilters,
                icon: const Icon(
                  Icons.filter_alt_off_rounded,
                ),
                label: const Text(
                  'Clear filters',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LabsLoadingView extends StatelessWidget {
  const _LabsLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _LabsErrorView extends StatelessWidget {
  const _LabsErrorView({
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
              'Unable to load labs',
              textAlign: TextAlign.center,
              style:
              AppTextStyles.headingMedium
                  .copyWith(
                color:
                theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style:
              AppTextStyles.bodyMedium
                  .copyWith(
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