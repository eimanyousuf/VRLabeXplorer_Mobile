import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/bullet_list.dart';
import '../../core/widgets/section_card.dart';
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
  final PracticalRepository _practicalRepository =
  PracticalRepository();

  late final Future<PracticalContent?> _contentFuture;

  bool _isLaunching = false;

  StudentPractical get practical => widget.practical;

  @override
  void initState() {
    super.initState();

    _contentFuture = _practicalRepository.loadContent(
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
        return AppColors.student;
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
      return 'Review VR Lab';
    }

    if (practical.isInProgress) {
      return 'Continue VR Lab';
    }

    return 'Start VR Lab';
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
        await _practicalRepository.startPractical(
          practical,
        );
      }

      final scenario =
      await _practicalRepository.getVrScenario(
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
    } catch (error) {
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

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              AppSpacing.screenPadding,
              120,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _LabHeader(
                  practical: practical,
                  content: content,
                  subjectColor: _subjectColor,
                  subjectIcon: _subjectIcon,
                  statusColor: _statusColor,
                ),

                const SizedBox(height: 24),

                if (content.theory.trim().isNotEmpty)
                  SectionCard(
                    title: 'Theory',
                    icon: Icons.menu_book_rounded,
                    color: _subjectColor,
                    child: Text(
                      content.theory,
                      style:
                      AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.55,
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
                      icon:
                      Icons.check_circle_outline_rounded,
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
                    icon:
                    Icons.format_list_numbered_rounded,
                    color: _subjectColor,
                    child: _NumberedList(
                      items: content.procedure,
                      color: _subjectColor,
                    ),
                  ),

                if (content.precautions.isNotEmpty)
                  SectionCard(
                    title: 'Precautions',
                    icon:
                    Icons.health_and_safety_outlined,
                    color: AppColors.warning,
                    child: BulletList(
                      items: content.precautions,
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.warning,
                    ),
                  ),

                if (content.observations
                    .trim()
                    .isNotEmpty)
                  SectionCard(
                    title: 'Observations',
                    icon: Icons.visibility_outlined,
                    color: AppColors.info,
                    child: Text(
                      content.observations,
                      style:
                      AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.55,
                      ),
                    ),
                  ),

                if (content.result.trim().isNotEmpty)
                  SectionCard(
                    title: 'Result',
                    icon: Icons.fact_check_outlined,
                    color: AppColors.success,
                    child: Text(
                      content.result,
                      style:
                      AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.55,
                      ),
                    ),
                  ),

                if (content.vivaQuestions.isNotEmpty)
                  SectionCard(
                    title: 'Viva Questions',
                    icon: Icons.question_answer_outlined,
                    color: AppColors.primary,
                    child: _VivaQuestionsList(
                      questions:
                      content.vivaQuestions,
                    ),
                  ),

                const SizedBox(height: 4),

                _CompletionNotice(
                  isCompleted: practical.isCompleted,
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
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(
              top: BorderSide(
                color: AppColors.border,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: 0.06,
                ),
                blurRadius: 16,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isLaunching
                  ? null
                  : _launchVrPractical,
              style: ElevatedButton.styleFrom(
                backgroundColor: _subjectColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusLarge,
                  ),
                ),
              ),
              icon: _isLaunching
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.2,
                ),
              )
                  : Icon(
                _launchButtonIcon,
                color: Colors.white,
              ),
              label: Text(
                _isLaunching
                    ? 'Opening Lab...'
                    : _launchButtonText,
              ),
            ),
          ),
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
            subjectColor.withValues(
              alpha: 0.74,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusExtraLarge,
        ),
        boxShadow: [
          BoxShadow(
            color: subjectColor.withValues(
              alpha: 0.22,
            ),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -30,
            child: Icon(
              subjectIcon,
              size: 140,
              color: Colors.white.withValues(
                alpha: 0.08,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                      BorderRadius.circular(20),
                    ),
                    child: Text(
                      practical.status,
                      style:
                      AppTextStyles.bodySmall.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Text(
                displayedTitle,
                style:
                AppTextStyles.headingLarge.copyWith(
                  color: Colors.white,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 9),

              Text(
                displayedSubject.isEmpty
                    ? 'Virtual laboratory'
                    : displayedSubject,
                style:
                AppTextStyles.bodyLarge.copyWith(
                  color: Colors.white.withValues(
                    alpha: 0.88,
                  ),
                ),
              ),

              if (content.practicalNumber > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Practical ${content.practicalNumber}',
                  style:
                  AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(
                      alpha: 0.82,
                    ),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const SizedBox(height: 18),

              Wrap(
                spacing: 18,
                runSpacing: 10,
                children: [
                  _HeaderDetail(
                    icon: Icons.grade_outlined,
                    text:
                    '${practical.totalMarks} marks',
                  ),
                  if (practical.dueDate.isNotEmpty)
                    _HeaderDetail(
                      icon: Icons.event_outlined,
                      text: practical.dueDate,
                    ),
                  if (practical.marksObtained != null)
                    _HeaderDetail(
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

class _HeaderDetail extends StatelessWidget {
  const _HeaderDetail({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 18,
        ),
        const SizedBox(width: 7),
        Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            color: Colors.white,
          ),
        ),
      ],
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
                    AppTextStyles.bodySmall.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    items[index],
                    style:
                    AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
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

class _VivaQuestionsList extends StatefulWidget {
  const _VivaQuestionsList({
    required this.questions,
  });

  final List<VivaQuestion> questions;

  @override
  State<_VivaQuestionsList> createState() {
    return _VivaQuestionsListState();
  }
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
              bottom:
              index == widget.questions.length - 1
                  ? 0
                  : 12,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(
                AppSpacing.radiusMedium,
              ),
              border: Border.all(
                color: AppColors.border,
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
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 27,
                          height: 27,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primary
                                .withValues(
                              alpha: 0.10,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style:
                            AppTextStyles.bodySmall
                                .copyWith(
                              color: AppColors.primary,
                              fontWeight:
                              FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            viva.question,
                            style:
                            AppTextStyles.bodyMedium
                                .copyWith(
                              color:
                              AppColors.textPrimary,
                              fontWeight:
                              FontWeight.w600,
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
                      Padding(
                        padding:
                        const EdgeInsets.only(
                          left: 37,
                        ),
                        child: Text(
                          viva.answer,
                          style:
                          AppTextStyles.bodyMedium
                              .copyWith(
                            height: 1.5,
                          ),
                        ),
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

class _CompletionNotice extends StatelessWidget {
  const _CompletionNotice({
    required this.isCompleted,
  });

  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (isCompleted
            ? AppColors.success
            : AppColors.info)
            .withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(
          AppSpacing.radiusLarge,
        ),
        border: Border.all(
          color: (isCompleted
              ? AppColors.success
              : AppColors.info)
              .withValues(alpha: 0.24),
        ),
      ),
      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Icon(
            isCompleted
                ? Icons.verified_rounded
                : Icons.info_outline_rounded,
            color: isCompleted
                ? AppColors.success
                : AppColors.info,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isCompleted
                  ? 'This practical has already been completed. You may reopen it for review.'
                  : 'Completion is unlocked only after the VR experiment reports that every required step has been performed.',
              style:
              AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                height: 1.45,
              ),
            ),
          ),
        ],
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
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(
          AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: subjectColor.withValues(
                  alpha: 0.10,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                subjectIcon,
                size: 48,
                color: subjectColor,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Practical guide unavailable',
              textAlign: TextAlign.center,
              style: AppTextStyles.headingMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'The written content for '
                  '${practical.practicalTitle} could not be matched. '
                  'You can still open the assigned VR experiment.',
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
          mainAxisAlignment:
          MainAxisAlignment.center,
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