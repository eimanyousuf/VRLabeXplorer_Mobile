import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/bullet_list.dart';
import '../../core/widgets/section_card.dart';
import '../../models/practical_content.dart';
import '../../models/student_practical.dart';
import '../../repositories/practical_repository.dart';

class LabDetailsScreen extends StatefulWidget {
  const LabDetailsScreen({
    super.key,
    required this.practical,
  });

  final StudentPractical practical;

  @override
  State<LabDetailsScreen> createState() => _LabDetailsScreenState();
}

class _LabDetailsScreenState extends State<LabDetailsScreen> {
  final PracticalRepository _practicalRepository =
  PracticalRepository();

  late final Future<PracticalContent?> _contentFuture;

  bool _isStarting = false;
  bool _isCompleting = false;

  StudentPractical get practical => widget.practical;

  @override
  void initState() {
    super.initState();

    _contentFuture = _practicalRepository.loadContent(
      practical,
    );
  }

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

  Future<void> _startPractical() async {
    if (_isStarting) {
      return;
    }

    setState(() {
      _isStarting = true;
    });

    try {
      await _practicalRepository.startPractical(
        practical,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practical started successfully.',
          ),
        ),
      );

      // VR launch screen will be connected later.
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
    } finally {
      if (mounted) {
        setState(() {
          _isStarting = false;
        });
      }
    }
  }

  Future<void> _completePractical() async {
    if (_isCompleting) {
      return;
    }

    final shouldComplete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Complete practical?',
          ),
          content: const Text(
            'This practical will be marked as completed.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Complete'),
            ),
          ],
        );
      },
    );

    if (shouldComplete != true || !mounted) {
      return;
    }

    setState(() {
      _isCompleting = true;
    });

    try {
      await _practicalRepository.completePractical(
        practical,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Practical marked as completed.',
          ),
        ),
      );

      Navigator.of(context).pop();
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
    } finally {
      if (mounted) {
        setState(() {
          _isCompleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lab Details'),
      ),
      body: FutureBuilder<PracticalContent?>(
        future: _contentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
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
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              130,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LabHeader(
                  practical: practical,
                  subjectColor: _subjectColor,
                  subjectIcon: _subjectIcon,
                  statusColor: _statusColor,
                ),

                const SizedBox(height: 24),

                if (content.theory.isNotEmpty)
                  SectionCard(
                    title: 'Theory',
                    icon: Icons.menu_book_rounded,
                    color: _subjectColor,
                    child: Text(
                      content.theory,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                if (content.objectives.isNotEmpty)
                  SectionCard(
                    title: 'Objectives',
                    icon: Icons.flag_rounded,
                    color: _subjectColor,
                    child: BulletList(
                      items: content.objectives,
                      icon: Icons.check_circle_outline_rounded,
                      color: _subjectColor,
                    ),
                  ),

                if (content.apparatus.isNotEmpty)
                  SectionCard(
                    title: 'Apparatus',
                    icon: Icons.inventory_2_outlined,
                    color: _subjectColor,
                    child: BulletList(
                      items: content.apparatus,
                      icon: Icons.circle,
                      color: _subjectColor,
                    ),
                  ),

                if (content.procedure.isNotEmpty)
                  SectionCard(
                    title: 'Procedure',
                    icon: Icons.format_list_numbered_rounded,
                    color: _subjectColor,
                    child: _NumberedList(
                      items: content.procedure,
                      color: _subjectColor,
                    ),
                  ),

                if (content.precautions.isNotEmpty)
                  SectionCard(
                    title: 'Precautions',
                    icon: Icons.health_and_safety_outlined,
                    color: AppColors.warning,
                    child: BulletList(
                      items: content.precautions,
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.warning,
                    ),
                  ),

                if (content.observations.isNotEmpty)
                  SectionCard(
                    title: 'Observations',
                    icon: Icons.visibility_outlined,
                    color: AppColors.info,
                    child: Text(
                      content.observations,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                if (content.result.isNotEmpty)
                  SectionCard(
                    title: 'Result',
                    icon: Icons.fact_check_outlined,
                    color: AppColors.success,
                    child: Text(
                      content.result,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                if (content.vivaQuestions.isNotEmpty)
                  SectionCard(
                    title: 'Viva Questions',
                    icon: Icons.quiz_outlined,
                    color: AppColors.primary,
                    child: _VivaQuestionsList(
                      questions: content.vivaQuestions,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            12,
            AppSpacing.screenPadding,
            14,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(
                color: AppColors.border,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isStarting
                      ? null
                      : _startPractical,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _subjectColor,
                  ),
                  icon: _isStarting
                      ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.2,
                    ),
                  )
                      : const Icon(
                    Icons.vrpano_rounded,
                  ),
                  label: Text(
                    practical.isPending
                        ? 'Start Lab'
                        : 'Launch Lab',
                  ),
                ),
              ),
              if (!practical.isCompleted) ...[
                const SizedBox(width: 12),
                SizedBox(
                  height: 54,
                  child: OutlinedButton(
                    onPressed: _isCompleting
                        ? null
                        : _completePractical,
                    child: _isCompleting
                        ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                      ),
                    )
                        : const Icon(
                      Icons.check_rounded,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LabHeader extends StatelessWidget {
  const _LabHeader({
    required this.practical,
    required this.subjectColor,
    required this.subjectIcon,
    required this.statusColor,
  });

  final StudentPractical practical;
  final Color subjectColor;
  final IconData subjectIcon;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            subjectColor,
            subjectColor.withValues(alpha: 0.78),
          ],
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusExtraLarge,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.18,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  subjectIcon,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  practical.status,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            practical.practicalTitle,
            style: AppTextStyles.headingLarge.copyWith(
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            practical.subject.isEmpty
                ? 'Virtual laboratory'
                : practical.subject,
            style: AppTextStyles.bodyLarge.copyWith(
              color: Colors.white.withValues(
                alpha: 0.88,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Icon(
                Icons.grade_outlined,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 7),
              Text(
                '${practical.totalMarks} marks',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                ),
              ),
              if (practical.dueDate.isNotEmpty) ...[
                const SizedBox(width: 18),
                const Icon(
                  Icons.event_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    practical.dueDate,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _NumberedList extends StatelessWidget {
  const _NumberedList({
    required this.items,
    required this.color,
  });

  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        items.length,
            (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == items.length - 1 ? 0 : 14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[index],
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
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

class _VivaQuestionsList extends StatefulWidget {
  const _VivaQuestionsList({
    required this.questions,
  });

  final List<VivaQuestion> questions;

  @override
  State<_VivaQuestionsList> createState() =>
      _VivaQuestionsListState();
}

class _VivaQuestionsListState
    extends State<_VivaQuestionsList> {
  final Set<int> _expandedQuestions = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        widget.questions.length,
            (index) {
          final viva = widget.questions[index];
          final isExpanded =
          _expandedQuestions.contains(index);

          return Container(
            margin: EdgeInsets.only(
              bottom: index ==
                  widget.questions.length - 1
                  ? 0
                  : 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(
                AppSpacing.radiusMedium,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(
                AppSpacing.radiusMedium,
              ),
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedQuestions.remove(index);
                  } else {
                    _expandedQuestions.add(index);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            viva.question,
                            style:
                            AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(
                          isExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    if (isExpanded) ...[
                      const SizedBox(height: 12),
                      Text(
                        viva.answer,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MissingContentView extends StatelessWidget {
  const _MissingContentView({
    required this.practical,
  });

  final StudentPractical practical;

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
              Icons.description_outlined,
              size: 58,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 18),
            const Text(
              'Content not available',
              style: AppTextStyles.headingMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'No practical content was found for '
                  '${practical.practicalTitle}.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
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
              size: 58,
              color: AppColors.error,
            ),
            const SizedBox(height: 18),
            const Text(
              'Unable to load lab',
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