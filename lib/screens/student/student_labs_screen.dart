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
  State<StudentLabsScreen> createState() => _StudentLabsScreenState();
}

class _StudentLabsScreenState extends State<StudentLabsScreen> {
  final PracticalRepository _practicalRepository =
  PracticalRepository();

  final List<String> _subjects = const [
    'All',
    'Physics',
    'Chemistry',
    'Biology',
  ];

  String _selectedSubject = 'All';
  String _searchQuery = '';

  List<StudentPractical> _filterPracticals(
      List<StudentPractical> practicals,
      ) {
    return practicals.where((practical) {
      final matchesSubject = _selectedSubject == 'All' ||
          practical.subject.trim().toLowerCase() ==
              _selectedSubject.toLowerCase();

      final query = _searchQuery.trim().toLowerCase();

      final matchesSearch = query.isEmpty ||
          practical.practicalTitle.toLowerCase().contains(query) ||
          practical.subject.toLowerCase().contains(query) ||
          practical.status.toLowerCase().contains(query);

      return matchesSubject && matchesSearch;
    }).toList();
  }

  Future<void> _startPractical(
      StudentPractical practical,
      ) async {
    try {
      if (practical.isPending) {
        await _practicalRepository.startPractical(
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

  Future<void> _openPracticalDetails(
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<List<StudentPractical>>(
        stream:
        _practicalRepository.watchAssignedPracticals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return _ErrorState(
              message:
              'Unable to load your virtual labs.\n${snapshot.error}',
            );
          }

          final practicals = snapshot.data ?? [];

          final filteredPracticals =
          _filterPracticals(practicals);

          final pendingCount = practicals.where((item) {
            return item.isPending;
          }).length;

          final inProgressCount = practicals.where((item) {
            return item.isInProgress;
          }).length;

          final completedCount = practicals.where((item) {
            return item.isCompleted;
          }).length;

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  AppSpacing.screenPadding,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Virtual Labs',
                        style:
                        AppTextStyles.headingLarge,
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Explore your assigned practical experiments.',
                        style:
                        AppTextStyles.bodyMedium,
                      ),

                      const SizedBox(height: 22),

                      _LabsSummary(
                        total: practicals.length,
                        pending: pendingCount,
                        inProgress: inProgressCount,
                        completed: completedCount,
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        decoration:
                        const InputDecoration(
                          hintText:
                          'Search practicals',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        height: 42,
                        child: ListView.separated(
                          scrollDirection:
                          Axis.horizontal,
                          itemCount: _subjects.length,
                          separatorBuilder:
                              (_, _) {
                            return const SizedBox(
                              width: 10,
                            );
                          },
                          itemBuilder:
                              (context, index) {
                            final subject =
                            _subjects[index];

                            final isSelected =
                                subject ==
                                    _selectedSubject;

                            return ChoiceChip(
                              label: Text(subject),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedSubject =
                                      subject;
                                });
                              },
                              selectedColor:
                              AppColors.student
                                  .withValues(
                                alpha: 0.14,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.student
                                    : AppColors.border,
                              ),
                              labelStyle:
                              AppTextStyles.label
                                  .copyWith(
                                color: isSelected
                                    ? AppColors.student
                                    : AppColors
                                    .textSecondary,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (filteredPracticals.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyLabsState(
                    hasAnyPractical:
                    practicals.isNotEmpty,
                    hasActiveFilter:
                    _selectedSubject != 'All' ||
                        _searchQuery
                            .trim()
                            .isNotEmpty,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    10,
                    AppSpacing.screenPadding,
                    110,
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
                      filteredPracticals[index];

                      return _PracticalCard(
                        practical: practical,
                        onOpen: () {
                          _openPracticalDetails(
                            practical,
                          );
                        },
                        onPrimaryAction: () {
                          if (practical.isPending) {
                            _startPractical(
                              practical,
                            );
                          } else {
                            _openPracticalDetails(
                              practical,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LabsSummary extends StatelessWidget {
  const _LabsSummary({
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryItem(
              label: 'Total',
              value: total,
              color: AppColors.student,
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryItem(
              label: 'Pending',
              value: pending,
              color: AppColors.info,
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryItem(
              label: 'Active',
              value: inProgress,
              color: AppColors.warning,
            ),
          ),
          const _SummaryDivider(),
          Expanded(
            child: _SummaryItem(
              label: 'Done',
              value: completed,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value.toString(),
          style:
          AppTextStyles.headingMedium.copyWith(
            color: color,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: AppTextStyles.bodySmall,
        ),
      ],
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 38,
      child: VerticalDivider(
        color: AppColors.border,
      ),
    );
  }
}

class _PracticalCard extends StatelessWidget {
  const _PracticalCard({
    required this.practical,
    required this.onPrimaryAction,
    required this.onOpen,
  });

  final StudentPractical practical;
  final VoidCallback onPrimaryAction;
  final VoidCallback onOpen;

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
        return AppColors.student;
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
        return Icons.vrpano_rounded;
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

  String get _buttonText {
    if (practical.isCompleted) {
      return 'Review Lab';
    }

    if (practical.isInProgress) {
      return 'Continue Lab';
    }

    return 'Start Lab';
  }

  IconData get _buttonIcon {
    if (practical.isCompleted) {
      return Icons.replay_rounded;
    }

    if (practical.isInProgress) {
      return Icons.play_circle_outline_rounded;
    }

    return Icons.play_arrow_rounded;
  }

  Color get _buttonColor {
    if (practical.isCompleted) {
      return AppColors.success;
    }

    if (practical.isInProgress) {
      return AppColors.warning;
    }

    return _subjectColor;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        child: Ink(
          padding: const EdgeInsets.all(
            AppSpacing.cardPadding,
          ),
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
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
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
                        alpha: 0.12,
                      ),
                      borderRadius:
                      BorderRadius.circular(
                        16,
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
                          practical
                              .practicalTitle,
                          maxLines: 2,
                          overflow:
                          TextOverflow
                              .ellipsis,
                          style: AppTextStyles
                              .headingSmall,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          practical.subject
                              .trim()
                              .isEmpty
                              ? 'Virtual laboratory'
                              : practical
                              .subject,
                          style:
                          AppTextStyles
                              .bodySmall
                              .copyWith(
                            color:
                            _subjectColor,
                            fontWeight:
                            FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration:
                    BoxDecoration(
                      color: _statusColor
                          .withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                      BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: Text(
                      practical.status,
                      style: AppTextStyles
                          .bodySmall
                          .copyWith(
                        color: _statusColor,
                        fontWeight:
                        FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Wrap(
                spacing: 18,
                runSpacing: 10,
                children: [
                  _PracticalDetail(
                    icon:
                    Icons.grade_outlined,
                    text:
                    '${practical.totalMarks} marks',
                  ),
                  if (practical
                      .dueDate.isNotEmpty)
                    _PracticalDetail(
                      icon:
                      Icons.event_outlined,
                      text:
                      practical.dueDate,
                    ),
                  if (practical
                      .marksObtained !=
                      null)
                    _PracticalDetail(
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

              SizedBox(
                width: double.infinity,
                height: 48,
                child:
                ElevatedButton.icon(
                  onPressed:
                  onPrimaryAction,
                  style:
                  ElevatedButton.styleFrom(
                    backgroundColor:
                    _buttonColor,
                  ),
                  icon: Icon(
                    _buttonIcon,
                    color: Colors.white,
                  ),
                  label: Text(
                    _buttonText,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Center(
                child: TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(
                    Icons
                        .description_outlined,
                    size: 19,
                  ),
                  label: const Text(
                    'View Lab Details',
                  ),
                  style:
                  TextButton.styleFrom(
                    foregroundColor:
                    _subjectColor,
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

class _PracticalDetail extends StatelessWidget {
  const _PracticalDetail({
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
        color ?? AppColors.textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 18,
          color: effectiveColor,
        ),
        const SizedBox(width: 7),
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

class _EmptyLabsState extends StatelessWidget {
  const _EmptyLabsState({
    required this.hasAnyPractical,
    required this.hasActiveFilter,
  });

  final bool hasAnyPractical;
  final bool hasActiveFilter;

  @override
  Widget build(BuildContext context) {
    final title = hasAnyPractical &&
        hasActiveFilter
        ? 'No matching labs found'
        : 'No virtual labs found';

    final message = hasAnyPractical &&
        hasActiveFilter
        ? 'Try changing the subject filter or search text.'
        : 'Your teacher-assigned practicals will appear here.';

    return Padding(
      padding: const EdgeInsets.all(
        AppSpacing.screenPadding,
      ),
      child: Column(
        mainAxisAlignment:
        MainAxisAlignment.center,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: AppColors.student
                  .withValues(
                alpha: 0.10,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.science_outlined,
              color: AppColors.student,
              size: 46,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style:
            AppTextStyles.headingMedium,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style:
            AppTextStyles.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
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
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 54,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong',
              style:
              AppTextStyles.headingMedium,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style:
              AppTextStyles.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}