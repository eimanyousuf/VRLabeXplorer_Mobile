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

  String _selectedSubject = 'All';

  final List<String> _subjects = const [
    'All',
    'Physics',
    'Chemistry',
    'Biology',
  ];

  List<StudentPractical> _filterPracticals(
      List<StudentPractical> practicals,
      ) {
    if (_selectedSubject == 'All') {
      return practicals;
    }

    return practicals.where((practical) {
      return practical.subject.toLowerCase() ==
          _selectedSubject.toLowerCase();
    }).toList();
  }

  Future<void> _startPractical(
      StudentPractical practical,
      ) async {
    try {
      await _practicalRepository.startPractical(practical);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${practical.practicalTitle} started.',
          ),
        ),
      );

      Navigator.of(context).push(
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

  void _openPracticalDetails(
      StudentPractical practical,
      ) {
    Navigator.of(context).push(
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
        stream: _practicalRepository.watchAssignedPracticals(),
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
                        style: AppTextStyles.headingLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Explore your assigned practical experiments.',
                        style: AppTextStyles.bodyMedium,
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 42,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _subjects.length,
                          separatorBuilder: (_, _) {
                            return const SizedBox(width: 10);
                          },
                          itemBuilder: (context, index) {
                            final subject = _subjects[index];

                            final isSelected =
                                subject == _selectedSubject;

                            return ChoiceChip(
                              label: Text(subject),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedSubject = subject;
                                });
                              },
                              selectedColor: AppColors.student
                                  .withValues(alpha: 0.14),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.student
                                    : AppColors.border,
                              ),
                              labelStyle:
                              AppTextStyles.label.copyWith(
                                color: isSelected
                                    ? AppColors.student
                                    : AppColors.textSecondary,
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
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyLabsState(),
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
                    itemCount: filteredPracticals.length,
                    separatorBuilder: (_, _) {
                      return const SizedBox(height: 16);
                    },
                    itemBuilder: (context, index) {
                      final practical =
                      filteredPracticals[index];

                      return _PracticalCard(
                        practical: practical,
                        onOpen: () {
                          _openPracticalDetails(practical);
                        },
                        onStart: () {
                          _startPractical(practical);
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

class _PracticalCard extends StatelessWidget {
  const _PracticalCard({
    required this.practical,
    required this.onStart,
    required this.onOpen,
  });

  final StudentPractical practical;
  final VoidCallback onStart;
  final VoidCallback onOpen;

  Color get _subjectColor {
    switch (practical.subject.toLowerCase()) {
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
    switch (practical.subject.toLowerCase()) {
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: _subjectColor.withValues(
                        alpha: 0.12,
                      ),
                      borderRadius:
                      BorderRadius.circular(16),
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
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          practical.practicalTitle,
                          style:
                          AppTextStyles.headingSmall,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          practical.subject.isEmpty
                              ? 'Virtual laboratory'
                              : practical.subject,
                          style:
                          AppTextStyles.bodySmall.copyWith(
                            color: _subjectColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(
                        alpha: 0.10,
                      ),
                      borderRadius:
                      BorderRadius.circular(20),
                    ),
                    child: Text(
                      practical.status,
                      style:
                      AppTextStyles.bodySmall.copyWith(
                        color: _statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.grade_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Total marks: ${practical.totalMarks}',
                    style: AppTextStyles.bodySmall,
                  ),
                  if (practical.dueDate.isNotEmpty) ...[
                    const SizedBox(width: 18),
                    const Icon(
                      Icons.event_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        practical.dueDate,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
              if (practical.marksObtained != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Marks obtained: '
                      '${practical.marksObtained}/'
                      '${practical.totalMarks}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: onStart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _subjectColor,
                  ),
                  icon: Icon(_buttonIcon),
                  label: Text(_buttonText),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(
                    Icons.description_outlined,
                    size: 19,
                  ),
                  label: const Text(
                    'View Lab Details',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: _subjectColor,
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

class _EmptyLabsState extends StatelessWidget {
  const _EmptyLabsState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(
        AppSpacing.screenPadding,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: AppColors.student.withValues(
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
          const Text(
            'No virtual labs found',
            style: AppTextStyles.headingMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your teacher-assigned practicals will appear here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium,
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 54,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong',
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